"""
Prova de que excluir a conta (DELETE /perfil) apaga TODOS os dados do aluno,
tabela por tabela, e não toca nos dados de outro aluno (direito de eliminação, LGPD).

Como funciona:
- Duas contas (A e B) recebem exatamente uma linha em cada tabela do banco.
- A conta A é excluída pela rota.
- Para cada tabela, o dono de cada linha é descoberto seguindo as chaves até o
  usuário: antes havia uma linha de A e uma de B; depois, só a de B.
- Se alguém criar uma tabela nova e esquecer de incluí-la aqui, o teste falha.

O teste roda duas vezes:
- FK desligada (padrão do SQLite): prova que o ORM sozinho apaga tudo, mesmo que
  as FKs do MySQL não tenham ON DELETE CASCADE.
- FK ligada (PRAGMA foreign_keys=ON): prova que a ordem dos DELETEs não viola
  nenhuma chave estrangeira, como o InnoDB do MySQL exigiria.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_excluir_conta -v
"""

from datetime import date, datetime, timedelta

from sqlalchemy import text

from app.extensions import db
from app.models import (
    Anotacao,
    Assunto,
    CodigoRedefinicaoSenha,
    CodigoTrocaEmail,
    ConversaIA,
    Dispositivo,
    DominioAssunto,
    Flashcard,
    Materia,
    MensagemIA,
    MetaEstudo,
    Notificacao,
    PapelMensagem,
    QuestaoQuestionario,
    Questionario,
    RespostaQuestionario,
    RevisaoFlashcard,
    SequenciaEstudo,
    SessaoEstudo,
    TentativaQuestionario,
    UsoIA,
    Usuario,
)

from tests.base import SENHA_PADRAO, TesteComBanco

AGORA = datetime(2026, 10, 14, 15, 0, 0)

# Como chegar ao id do usuário dono de uma linha de cada tabela.
DONO_DA_LINHA = {
    Usuario: lambda u: u.id,
    Materia: lambda m: m.usuario_id,
    Assunto: lambda a: a.materia.usuario_id,
    Flashcard: lambda f: f.assunto.materia.usuario_id,
    RevisaoFlashcard: lambda r: r.flashcard.assunto.materia.usuario_id,
    Questionario: lambda q: q.assunto.materia.usuario_id,
    QuestaoQuestionario: lambda q: q.questionario.assunto.materia.usuario_id,
    TentativaQuestionario: lambda t: t.id_usuario,
    RespostaQuestionario: lambda r: r.tentativa.id_usuario,
    Anotacao: lambda a: a.assunto.materia.usuario_id,
    DominioAssunto: lambda d: d.id_usuario,
    SessaoEstudo: lambda s: s.id_usuario,
    SequenciaEstudo: lambda s: s.id_usuario,
    MetaEstudo: lambda m: m.id_usuario,
    Notificacao: lambda n: n.id_usuario,
    Dispositivo: lambda d: d.id_usuario,
    ConversaIA: lambda c: c.id_usuario,
    MensagemIA: lambda m: m.conversa.id_usuario,
    UsoIA: lambda u: u.id_usuario,
    CodigoRedefinicaoSenha: lambda c: c.id_usuario,
    CodigoTrocaEmail: lambda c: c.id_usuario,
}


def criar_um_de_cada(id_usuario, sufixo):
    """Uma linha em cada tabela, toda ligada ao usuário (direta ou indiretamente)."""
    materia = Materia(usuario_id=id_usuario, nome="Matemática")
    assunto = Assunto(materia=materia, nome="Frações")
    flashcard = Flashcard(assunto=assunto, pergunta="1/2 + 1/2?", resposta="1", proxima_revisao=date(2026, 10, 15))
    questionario = Questionario(assunto=assunto)
    questao = QuestaoQuestionario(
        questionario=questionario, enunciado="1/2 de 4?", alternativas=["1", "2"], alternativa_correta="2"
    )
    tentativa = TentativaQuestionario(questionario=questionario, id_usuario=id_usuario, pontuacao=100)
    anotacao = Anotacao(assunto=assunto, titulo="Resumo", conteudo="Frações são partes.")
    sessao = SessaoEstudo(
        id_usuario=id_usuario, assunto=assunto, titulo="Revisar frações",
        inicio_previsto=AGORA, fim_previsto=AGORA + timedelta(hours=1),
    )
    conversa = ConversaIA(id_usuario=id_usuario, assunto=assunto, titulo="Dúvidas")
    # A resposta pertence à tentativa e à questão ao mesmo tempo.
    questao.respostas.append(
        RespostaQuestionario(tentativa=tentativa, alternativa_selecionada="2", correta=True)
    )

    db.session.add_all([
        materia, assunto, flashcard, questionario, questao, tentativa, anotacao, sessao, conversa,
        RevisaoFlashcard(flashcard=flashcard, qualidade=4),
        DominioAssunto(id_usuario=id_usuario, assunto=assunto),
        SequenciaEstudo(id_usuario=id_usuario, sequencia_atual=3, maior_sequencia=5),
        MetaEstudo(id_usuario=id_usuario, meta_diaria_minutos=60, atualizado_em=AGORA),
        Notificacao(
            id_usuario=id_usuario, sessao_estudo=sessao, titulo="Lembrete", corpo="Hora de estudar",
            agendado_para=AGORA, chave=f"lembrete-{sufixo}",
        ),
        Dispositivo(id_usuario=id_usuario, token_fcm=f"token-fcm-{sufixo}", plataforma="android"),
        MensagemIA(
            conversa=conversa, papel=PapelMensagem.assistente, conteudo="Veja o questionário.",
            questionario_gerado=questionario, anotacao_gerada=anotacao,
        ),
        UsoIA(id_usuario=id_usuario, data=date(2026, 10, 14), total_requisicoes=1),
        CodigoRedefinicaoSenha(
            id_usuario=id_usuario, codigo_hash="hash", criado_em=AGORA, expira_em=AGORA + timedelta(minutes=15),
        ),
        CodigoTrocaEmail(
            id_usuario=id_usuario, email_novo=f"novo{sufixo}@teste.com", codigo_hash="hash",
            criado_em=AGORA, expira_em=AGORA + timedelta(minutes=15),
        ),
    ])
    db.session.commit()


class ExcluirContaApagaTudoTest(TesteComBanco):
    ligar_chaves_estrangeiras = False

    def setUp(self):
        super().setUp()
        if self.ligar_chaves_estrangeiras:
            db.session.execute(text("PRAGMA foreign_keys=ON"))
            db.session.commit()
            ligado = db.session.execute(text("PRAGMA foreign_keys")).scalar()
            self.assertEqual(ligado, 1, "o SQLite não ligou a verificação de chaves estrangeiras")

        self.id_a, self.headers_a = self.criar_usuario_logado("ana@teste.com")
        self.id_b, _ = self.criar_usuario_logado("bruno@teste.com")
        criar_um_de_cada(self.id_a, "a")
        criar_um_de_cada(self.id_b, "b")

    def donos_por_tabela(self):
        db.session.expire_all()  # relê do banco, não do que ficou em memória
        return {
            modelo.__tablename__: sorted(dono(linha) for linha in modelo.query.all())
            for modelo, dono in DONO_DA_LINHA.items()
        }

    def test_cobre_todas_as_tabelas_do_banco(self):
        cobertas = {modelo.__tablename__ for modelo in DONO_DA_LINHA}
        self.assertEqual(cobertas, set(db.metadata.tables), "tabela sem cobertura neste teste")

    def test_exclusao_apaga_todos_os_dados_do_aluno_e_preserva_os_do_outro(self):
        antes = self.donos_por_tabela()
        for tabela, donos in antes.items():
            with self.subTest(tabela=tabela, momento="antes"):
                self.assertEqual(donos, sorted([self.id_a, self.id_b]))

        resposta = self.cliente.delete("/perfil", json={"senha": SENHA_PADRAO}, headers=self.headers_a)
        self.assertEqual(resposta.status_code, 200, resposta.get_data(as_text=True))

        depois = self.donos_por_tabela()
        for tabela, donos in depois.items():
            with self.subTest(tabela=tabela, momento="depois"):
                self.assertEqual(donos, [self.id_b])


class ExcluirContaComChavesEstrangeirasTest(ExcluirContaApagaTudoTest):
    ligar_chaves_estrangeiras = True
