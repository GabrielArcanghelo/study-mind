"""
Modelos SQLAlchemy — Sistema de Estudos Personalizado

Nomes de tabela e coluna em português, para bater exatamente com as tabelas
já criadas no MySQL via criar_tabelas_sistema_estudos.sql. Isso é essencial:
o Flask-Migrate compara este arquivo com o banco real, então qualquer
divergência de nome vira uma migração tentando "consertar" algo que já está
correto.
"""

import enum

from sqlalchemy import UniqueConstraint

from .extensions import db
from .utils import datas
from .utils.datas import hoje_aluno


def _agora():
    """Default das colunas de data. Chama pelo módulo, e não guarda a função,
    para que o patch de `app.utils.datas.agora_utc` nos testes também valha aqui."""
    return datas.agora_utc()


# ---------------------------------------------------------------------------
# Enums (nome do membro = valor armazenado no MySQL, igual ao ENUM(...) do .sql)
# ---------------------------------------------------------------------------

class OrigemQuestionario(enum.Enum):
    ia = "ia"
    manual = "manual"


class OrigemAnotacao(enum.Enum):
    usuario = "usuario"
    ia = "ia"


class TipoSessao(enum.Enum):
    flashcard = "flashcard"
    questionario = "questionario"
    anotacao = "anotacao"
    livre = "livre"


class StatusSessao(enum.Enum):
    pendente = "pendente"
    em_andamento = "em_andamento"
    concluida = "concluida"
    perdida = "perdida"
    cancelada = "cancelada"


class StatusNotificacao(enum.Enum):
    pendente = "pendente"
    enviada = "enviada"
    falhou = "falhou"


class PapelMensagem(enum.Enum):
    usuario = "usuario"
    assistente = "assistente"


class IntencaoMensagem(enum.Enum):
    conversa = "conversa"
    gerar_questionario = "gerar_questionario"
    gerar_flashcards = "gerar_flashcards"
    gerar_resumo = "gerar_resumo"
    dica_estudo = "dica_estudo"


# ---------------------------------------------------------------------------
# 1. Usuários
# ---------------------------------------------------------------------------

class Usuario(db.Model):
    __tablename__ = "usuario"

    id = db.Column(db.Integer, primary_key=True)
    nome = db.Column(db.String(120), nullable=False)
    email = db.Column(db.String(150), unique=True, nullable=False, index=True)
    senha_hash = db.Column(db.String(255), nullable=False)
    token = db.Column(db.String(255), nullable=True)
    dt_cadastro = db.Column(db.DateTime, default=_agora, nullable=False)
    # Última troca de senha (UTC, sem frações de segundo). O valor vai dentro de
    # cada token; um token com valor diferente do atual é recusado (sessão antiga).
    senha_alterada_em = db.Column(db.DateTime, nullable=True)

    materias = db.relationship("Materia", backref="usuario", cascade="all, delete-orphan")
    sessoes_estudo = db.relationship("SessaoEstudo", backref="usuario", cascade="all, delete-orphan")
    notificacoes = db.relationship("Notificacao", backref="usuario", cascade="all, delete-orphan")
    conversas_ia = db.relationship("ConversaIA", backref="usuario", cascade="all, delete-orphan")
    usos_ia = db.relationship("UsoIA", backref="usuario", cascade="all, delete-orphan")
    tentativas_questionario = db.relationship("TentativaQuestionario", backref="usuario", cascade="all, delete-orphan")
    dominios = db.relationship("DominioAssunto", backref="usuario", cascade="all, delete-orphan")
    codigos_redefinicao = db.relationship("CodigoRedefinicaoSenha", backref="usuario", cascade="all, delete-orphan")
    codigos_troca_email = db.relationship("CodigoTrocaEmail", cascade="all, delete-orphan")
    # Sem backref: só existem para que excluir a conta (DELETE /perfil) apague também
    # estas tabelas pelo ORM, sem depender do ON DELETE CASCADE do banco.
    sequencia_estudo = db.relationship("SequenciaEstudo", uselist=False, cascade="all, delete-orphan")
    meta_estudo = db.relationship("MetaEstudo", uselist=False, cascade="all, delete-orphan")
    dispositivos = db.relationship("Dispositivo", cascade="all, delete-orphan")


# ---------------------------------------------------------------------------
# 2. Estrutura de conteúdo
# ---------------------------------------------------------------------------

class Materia(db.Model):
    __tablename__ = "materias"

    id = db.Column(db.Integer, primary_key=True)
    usuario_id = db.Column(db.Integer, db.ForeignKey("usuario.id", ondelete="CASCADE"), nullable=False)
    nome = db.Column(db.String(100), nullable=False)
    cor = db.Column(db.String(7), nullable=True)
    dt_cadastro = db.Column(db.DateTime, default=_agora, nullable=False)

    assuntos = db.relationship("Assunto", backref="materia", cascade="all, delete-orphan")


class Assunto(db.Model):
    __tablename__ = "assuntos"

    id = db.Column(db.Integer, primary_key=True)
    materias_id = db.Column(db.Integer, db.ForeignKey("materias.id", ondelete="CASCADE"), nullable=False)
    nome = db.Column(db.String(150), nullable=False)
    descricao = db.Column(db.Text, nullable=True)
    dt_cadastro = db.Column(db.DateTime, default=_agora, nullable=False)
    flashcards = db.relationship("Flashcard", backref="assunto", cascade="all, delete-orphan")
    questionarios = db.relationship("Questionario", backref="assunto", cascade="all, delete-orphan")
    anotacoes = db.relationship("Anotacao", backref="assunto", cascade="all, delete-orphan")
    sessoes_estudo = db.relationship("SessaoEstudo", backref="assunto")
    dominios = db.relationship("DominioAssunto", backref="assunto", cascade="all, delete-orphan")
    conversas_ia = db.relationship("ConversaIA", backref="assunto")


# ---------------------------------------------------------------------------
# 3. Repetição espaçada
# ---------------------------------------------------------------------------

class Flashcard(db.Model):
    __tablename__ = "flashcards"

    id = db.Column(db.Integer, primary_key=True)
    id_assunto = db.Column(db.Integer, db.ForeignKey("assuntos.id", ondelete="CASCADE"), nullable=False)
    pergunta = db.Column(db.Text, nullable=False)
    resposta = db.Column(db.Text, nullable=False)
    fator_facilidade = db.Column(db.Float, default=2.5, nullable=False)
    intervalo_dias = db.Column(db.Integer, default=1, nullable=False)
    repeticoes = db.Column(db.Integer, default=0, nullable=False)
    proxima_revisao = db.Column(db.Date, nullable=False, index=True)
    # facil | medio | dificil; NULL = "não informada" (criados antes do Bloco 15)
    dificuldade = db.Column(db.String(10), nullable=True)

    revisoes = db.relationship("RevisaoFlashcard", backref="flashcard", cascade="all, delete-orphan")


class RevisaoFlashcard(db.Model):
    __tablename__ = "revisoes_flashcard"

    id = db.Column(db.Integer, primary_key=True)
    id_flashcard = db.Column(db.Integer, db.ForeignKey("flashcards.id", ondelete="CASCADE"), nullable=False)
    # index: a tela de desempenho (Bloco 16) filtra as revisões por período.
    revisado_em = db.Column(db.DateTime, default=_agora, nullable=False, index=True)
    qualidade = db.Column(db.SmallInteger, nullable=False)
    # Tempo de lembrar: da pergunta na tela até "Mostrar resposta" (0 a 600 s).
    # NULL = revisão sem tempo, que fica fora da tela de desempenho.
    tempo_resposta_segundos = db.Column(db.Integer, nullable=True)


# ---------------------------------------------------------------------------
# 4. Questionários
# ---------------------------------------------------------------------------

class Questionario(db.Model):
    __tablename__ = "questionarios"

    id = db.Column(db.Integer, primary_key=True)
    id_assunto = db.Column(db.Integer, db.ForeignKey("assuntos.id", ondelete="CASCADE"), nullable=False)
    origem = db.Column(db.Enum(OrigemQuestionario), nullable=False, default=OrigemQuestionario.manual)
    criado_em = db.Column(db.DateTime, default=_agora, nullable=False)
    # facil | medio | dificil; NULL = "não informada" (criados antes do Bloco 15)
    dificuldade = db.Column(db.String(10), nullable=True)
    # Estilo de banca pedido na geração (ex.: "Cebraspe", "FGV"); NULL = genérico
    banca = db.Column(db.String(100), nullable=True)

    questoes = db.relationship("QuestaoQuestionario", backref="questionario", cascade="all, delete-orphan")
    tentativas = db.relationship("TentativaQuestionario", backref="questionario", cascade="all, delete-orphan")


class QuestaoQuestionario(db.Model):
    __tablename__ = "questoes_questionario"

    id = db.Column(db.Integer, primary_key=True)
    id_questionario = db.Column(db.Integer, db.ForeignKey("questionarios.id", ondelete="CASCADE"), nullable=False)
    enunciado = db.Column(db.Text, nullable=False)
    alternativas = db.Column(db.JSON, nullable=False)
    # TEXT, e não VARCHAR(255): alternativas no estilo FGV/FCC podem ser longas,
    # e um texto maior que a coluna derrubaria o salvamento do questionário.
    alternativa_correta = db.Column(db.Text, nullable=False)
    explicacao = db.Column(db.Text, nullable=True)

    # Garante que o ORM apaga as respostas antes da questão (senão a FK seria violada).
    respostas = db.relationship("RespostaQuestionario", cascade="all, delete-orphan")


class TentativaQuestionario(db.Model):
    __tablename__ = "tentativas_questionario"
    # A tela de desempenho (Bloco 16) busca as tentativas do aluno por período.
    __table_args__ = (db.Index("ix_tentativas_usuario_concluido", "id_usuario", "concluido_em"),)

    id = db.Column(db.Integer, primary_key=True)
    id_questionario = db.Column(db.Integer, db.ForeignKey("questionarios.id", ondelete="CASCADE"), nullable=False)
    id_usuario = db.Column(db.Integer, db.ForeignKey("usuario.id", ondelete="CASCADE"), nullable=False)
    pontuacao = db.Column(db.Float, nullable=False)
    concluido_em = db.Column(db.DateTime, default=_agora, nullable=False)

    respostas = db.relationship("RespostaQuestionario", backref="tentativa", cascade="all, delete-orphan")


class RespostaQuestionario(db.Model):
    __tablename__ = "respostas_questionario"

    id = db.Column(db.Integer, primary_key=True)
    id_tentativa = db.Column(db.Integer, db.ForeignKey("tentativas_questionario.id", ondelete="CASCADE"), nullable=False)
    id_questao = db.Column(db.Integer, db.ForeignKey("questoes_questionario.id", ondelete="CASCADE"), nullable=False)
    alternativa_selecionada = db.Column(db.Text, nullable=False)  # mesmo tamanho da alternativa_correta
    correta = db.Column(db.Boolean, nullable=False)
    # Tempo em foco na questão até a última escolha de alternativa (0 a 600 s).
    # NULL = resposta anterior ao Bloco 16, que fica fora da tela de desempenho.
    tempo_resposta_segundos = db.Column(db.Integer, nullable=True)


# ---------------------------------------------------------------------------
# 5. Anotações e resumos
# ---------------------------------------------------------------------------

class Anotacao(db.Model):
    __tablename__ = "anotacoes"

    id = db.Column(db.Integer, primary_key=True)
    id_assunto = db.Column(db.Integer, db.ForeignKey("assuntos.id", ondelete="CASCADE"), nullable=False)
    titulo = db.Column(db.String(150), nullable=False)
    conteudo = db.Column(db.Text, nullable=False)
    origem = db.Column(db.Enum(OrigemAnotacao), nullable=False, default=OrigemAnotacao.usuario)
    criado_em = db.Column(db.DateTime, default=_agora, nullable=False)
    atualizado_em = db.Column(db.DateTime, default=_agora, onupdate=_agora, nullable=False)


# ---------------------------------------------------------------------------
# 6. Métricas / dashboard
# ---------------------------------------------------------------------------

class DominioAssunto(db.Model):
    __tablename__ = "dominio_assunto"
    __table_args__ = (UniqueConstraint("id_usuario", "id_assunto", name="uq_dominio_usuario_assunto"),)

    id = db.Column(db.Integer, primary_key=True)
    id_usuario = db.Column(db.Integer, db.ForeignKey("usuario.id", ondelete="CASCADE"), nullable=False)
    id_assunto = db.Column(db.Integer, db.ForeignKey("assuntos.id", ondelete="CASCADE"), nullable=False)
    coeficiente_dominio = db.Column(db.Numeric(5, 2), default=0, nullable=False)
    total_interacoes = db.Column(db.Integer, default=0, nullable=False)
    interacoes_corretas = db.Column(db.Integer, default=0, nullable=False)
    ultima_vez_estudado = db.Column(db.DateTime, nullable=True)
    atualizado_em = db.Column(db.DateTime, default=_agora, onupdate=_agora, nullable=False)


# ---------------------------------------------------------------------------
# 7. Agenda e notificações
# ---------------------------------------------------------------------------

class SessaoEstudo(db.Model):
    __tablename__ = "sessoes_estudo"
    # Busca do tempo estudado no período (metas): concluídas do aluno por concluida_em.
    # O histórico (US07) usa o segundo índice para canceladas/perdidas, por inicio_previsto.
    __table_args__ = (
        db.Index("ix_sessoes_usuario_status_concluida", "id_usuario", "status", "concluida_em"),
        db.Index("ix_sessoes_usuario_status_inicio", "id_usuario", "status", "inicio_previsto"),
    )

    id = db.Column(db.Integer, primary_key=True)
    id_usuario = db.Column(db.Integer, db.ForeignKey("usuario.id", ondelete="CASCADE"), nullable=False)
    id_assunto = db.Column(db.Integer, db.ForeignKey("assuntos.id", ondelete="SET NULL"), nullable=True)
    titulo = db.Column(db.String(150), nullable=False)
    tipo_sessao = db.Column(db.Enum(TipoSessao), nullable=False, default=TipoSessao.livre)
    # "Estudar agora": nasce em andamento, sem horário marcado. fim_previsto guarda o teto (4 h).
    imediata = db.Column(db.Boolean, nullable=False, default=False, server_default=db.false())
    inicio_previsto = db.Column(db.DateTime, nullable=False, index=True)
    fim_previsto = db.Column(db.DateTime, nullable=False)
    status = db.Column(db.Enum(StatusSessao), nullable=False, default=StatusSessao.pendente)
    iniciada_em = db.Column(db.DateTime, nullable=True)
    concluida_em = db.Column(db.DateTime, nullable=True)
    criado_em = db.Column(db.DateTime, default=_agora, nullable=False)

    notificacoes = db.relationship("Notificacao", backref="sessao_estudo", cascade="all, delete-orphan")

class SequenciaEstudo(db.Model):
    __tablename__ = "sequencia_estudos"

    id = db.Column(db.Integer, primary_key=True)
    id_usuario = db.Column(db.Integer, db.ForeignKey("usuario.id", ondelete="CASCADE"), nullable=False, unique=True)
    sequencia_atual = db.Column(db.Integer, nullable=False, default=0)
    maior_sequencia = db.Column(db.Integer, nullable=False, default=0)
    ultimo_dia_estudado = db.Column(db.Date, nullable=True)
    atualizado_em = db.Column(db.DateTime, default=_agora, onupdate=_agora, nullable=False)


class MetaEstudo(db.Model):
    """Metas atuais do aluno, em minutos de estudo. NULL = sem meta no período."""

    __tablename__ = "metas_estudo"

    id = db.Column(db.Integer, primary_key=True)
    id_usuario = db.Column(db.Integer, db.ForeignKey("usuario.id", ondelete="CASCADE"), nullable=False, unique=True)
    meta_diaria_minutos = db.Column(db.Integer, nullable=True)
    meta_semanal_minutos = db.Column(db.Integer, nullable=True)
    # Sem default: o serviço preenche com agora_utc(), que os testes conseguem simular.
    atualizado_em = db.Column(db.DateTime, nullable=False)


class Notificacao(db.Model):
    __tablename__ = "notificacoes"

    id = db.Column(db.Integer, primary_key=True)
    id_usuario = db.Column(db.Integer, db.ForeignKey("usuario.id", ondelete="CASCADE"), nullable=False)
    id_sessao_estudo = db.Column(db.Integer, db.ForeignKey("sessoes_estudo.id", ondelete="CASCADE"), nullable=True)
    titulo = db.Column(db.String(150), nullable=False)
    corpo = db.Column(db.Text, nullable=False)
    agendado_para = db.Column(db.DateTime, nullable=False, index=True)
    enviado_em = db.Column(db.DateTime, nullable=True)
    # Preenchido quando o aluno vê a notificação no app; vale para todos os aparelhos.
    lida_em = db.Column(db.DateTime, nullable=True)
    status = db.Column(db.Enum(StatusNotificacao), nullable=False, default=StatusNotificacao.pendente)
    tipo = db.Column(db.String(30), nullable=False, default="lembrete")
    chave = db.Column(db.String(100), nullable=True, unique=True)
    
class Dispositivo(db.Model):
    __tablename__ = "dispositivos"

    id = db.Column(db.Integer, primary_key=True)
    id_usuario = db.Column(db.Integer, db.ForeignKey("usuario.id", ondelete="CASCADE"), nullable=False)
    token_fcm = db.Column(db.String(255), nullable=False, unique=True)
    plataforma = db.Column(db.String(20), nullable=True)
    criado_em = db.Column(db.DateTime, default=_agora, nullable=False)


# ---------------------------------------------------------------------------
# 8. Assistente conversacional (IA)
# ---------------------------------------------------------------------------

class ConversaIA(db.Model):
    __tablename__ = "conversas_ia"

    id = db.Column(db.Integer, primary_key=True)
    id_usuario = db.Column(db.Integer, db.ForeignKey("usuario.id", ondelete="CASCADE"), nullable=False)
    id_assunto = db.Column(db.Integer, db.ForeignKey("assuntos.id", ondelete="SET NULL"), nullable=True)
    titulo = db.Column(db.String(150), nullable=True)
    criado_em = db.Column(db.DateTime, default=_agora, nullable=False)
    atualizado_em = db.Column(db.DateTime, default=_agora, onupdate=_agora, nullable=False)

    mensagens = db.relationship(
        "MensagemIA",
        backref="conversa",
        cascade="all, delete-orphan",
        # criado_em tem precisão de segundos no MySQL: pergunta e resposta caem
        # no mesmo segundo, então o id desempata e mantém a ordem da conversa.
        order_by=lambda: [MensagemIA.criado_em, MensagemIA.id],
    )


class MensagemIA(db.Model):
    __tablename__ = "mensagens_ia"

    id = db.Column(db.Integer, primary_key=True)
    id_conversa = db.Column(db.Integer, db.ForeignKey("conversas_ia.id", ondelete="CASCADE"), nullable=False)
    papel = db.Column(db.Enum(PapelMensagem), nullable=False)
    conteudo = db.Column(db.Text, nullable=False)
    intencao = db.Column(db.Enum(IntencaoMensagem), nullable=True)
    id_questionario_gerado = db.Column(db.Integer, db.ForeignKey("questionarios.id", ondelete="SET NULL"), nullable=True)
    id_anotacao_gerada = db.Column(db.Integer, db.ForeignKey("anotacoes.id", ondelete="SET NULL"), nullable=True)
    tokens_utilizados = db.Column(db.Integer, nullable=True)
    criado_em = db.Column(db.DateTime, default=_agora, nullable=False)

    questionario_gerado = db.relationship("Questionario")
    anotacao_gerada = db.relationship("Anotacao")


class UsoIA(db.Model):
    __tablename__ = "uso_ia"
    __table_args__ = (UniqueConstraint("id_usuario", "data", name="uq_uso_ia_usuario_data"),)

    id = db.Column(db.Integer, primary_key=True)
    id_usuario = db.Column(db.Integer, db.ForeignKey("usuario.id", ondelete="CASCADE"), nullable=False)
    data = db.Column(db.Date, default=hoje_aluno, nullable=False)
    total_requisicoes = db.Column(db.Integer, default=0, nullable=False)
    tokens_utilizados = db.Column(db.Integer, default=0, nullable=False)


# ---------------------------------------------------------------------------
# 9. Recuperação de senha
# ---------------------------------------------------------------------------

class CodigoRedefinicaoSenha(db.Model):
    """Código de 6 dígitos enviado por e-mail. Só o hash é guardado."""

    __tablename__ = "codigos_redefinicao_senha"

    id = db.Column(db.Integer, primary_key=True)
    id_usuario = db.Column(db.Integer, db.ForeignKey("usuario.id", ondelete="CASCADE"), nullable=False, index=True)
    codigo_hash = db.Column(db.String(255), nullable=False)
    # Sem default: o serviço preenche com agora_utc(), que os testes conseguem simular.
    criado_em = db.Column(db.DateTime, nullable=False)
    expira_em = db.Column(db.DateTime, nullable=False)
    tentativas = db.Column(db.Integer, nullable=False, default=0)
    usado_em = db.Column(db.DateTime, nullable=True)


class CodigoTrocaEmail(db.Model):
    """
    Código de 6 dígitos enviado ao e-mail NOVO na troca de e-mail do Perfil.
    Tabela separada da redefinição de senha: lá o pedido novo apaga os códigos
    anteriores, e um fluxo não pode apagar o código do outro.
    """

    __tablename__ = "codigos_troca_email"

    id = db.Column(db.Integer, primary_key=True)
    id_usuario = db.Column(db.Integer, db.ForeignKey("usuario.id", ondelete="CASCADE"), nullable=False, index=True)
    email_novo = db.Column(db.String(150), nullable=False)  # mesmo tamanho de usuario.email
    codigo_hash = db.Column(db.String(255), nullable=False)
    # Sem default: o serviço preenche com agora_utc(), que os testes conseguem simular.
    criado_em = db.Column(db.DateTime, nullable=False)
    expira_em = db.Column(db.DateTime, nullable=False)
    tentativas = db.Column(db.Integer, nullable=False, default=0)
    usado_em = db.Column(db.DateTime, nullable=True)
