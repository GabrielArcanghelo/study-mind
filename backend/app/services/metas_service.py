"""
Metas de estudo em minutos (US05, US08, RN04).

Tempo estudado (RN04: "tempo/atividades de estudo efetivamente concluídas"):
- sessões CONCLUÍDAS (concluida_em − iniciada_em, já limitado à duração planejada
  em concluir_sessao), no dia do aluno (UTC-3) do concluida_em;
- tempo de resposta dos flashcards revisados (revisado_em) e das questões
  respondidas (concluido_em da tentativa), no dia do aluno em que aconteceram.
Flashcard ou questão respondidos DENTRO de uma sessão (concluída ou em andamento)
não somam de novo: o cronômetro da sessão já mede esse tempo. Resposta sem
tempo (app antigo) não soma nada. A semana começa na segunda.
Guardamos só a meta atual: mudar a meta no meio da semana recalcula o percentual
com o valor novo.
"""

import math
from datetime import timedelta

from ..extensions import db
from ..models import (
    Assunto,
    Flashcard,
    Materia,
    MetaEstudo,
    RespostaQuestionario,
    RevisaoFlashcard,
    SessaoEstudo,
    StatusSessao,
    TentativaQuestionario,
)
from ..utils import datas

LIMITE_META_DIARIA = 720     # 12 h
LIMITE_META_SEMANAL = 5040   # 12 h × 7 dias
_LIMITES = {"meta_diaria_minutos": LIMITE_META_DIARIA, "meta_semanal_minutos": LIMITE_META_SEMANAL}


def validar_metas(dados):
    """({campo: valor}, None) ou (None, erro). Campo ausente não muda; null remove a meta."""
    valores = {}
    for campo, limite in _LIMITES.items():
        if campo not in dados:
            continue
        valor = dados[campo]
        # bool é subclasse de int em Python: sem esse teste, true viraria 1 minuto.
        if valor is not None and (
            isinstance(valor, bool) or not isinstance(valor, int) or not 1 <= valor <= limite
        ):
            return None, f"O campo {campo} deve ser um número inteiro de 1 a {limite}, ou null para remover a meta."
        valores[campo] = valor
    if not valores:
        return None, "Envie meta_diaria_minutos e/ou meta_semanal_minutos."
    return valores, None


def definir_metas(id_usuario, valores):
    meta = MetaEstudo.query.filter_by(id_usuario=id_usuario).first()
    if meta is None:
        meta = MetaEstudo(id_usuario=id_usuario)
        db.session.add(meta)
    for campo, valor in valores.items():
        setattr(meta, campo, valor)
    meta.atualizado_em = datas.agora_utc()
    db.session.commit()


def _progresso(meta_minutos, segundos):
    minutos = segundos // 60
    return {
        "meta_minutos": meta_minutos,
        "minutos_estudados": minutos,
        # Sem teto: 72 de 60 min = 120.0 (o app limita só a barra).
        "percentual": round(minutos / meta_minutos * 100, 1) if meta_minutos else None,
    }


def obter_progresso_metas(id_usuario, hoje=None):
    """`hoje` permite ao job de notificações usar o mesmo dia da sua única leitura do relógio."""
    hoje = hoje or datas.hoje_aluno()
    segunda = hoje - timedelta(days=hoje.weekday())
    inicio_hoje = datas.inicio_do_dia_utc(hoje)
    inicio_semana = datas.inicio_do_dia_utc(segunda)

    # Uma leitura para a semana inteira; o dia de hoje é um recorte dela.
    segundos_semana = segundos_hoje = 0
    for instante, segundos in _tempos_de_estudo(id_usuario, inicio_semana, inicio_semana + timedelta(days=7)):
        segundos_semana += segundos
        if inicio_hoje <= instante < inicio_hoje + timedelta(days=1):
            segundos_hoje += segundos

    meta = MetaEstudo.query.filter_by(id_usuario=id_usuario).first()
    return {
        "diaria": _progresso(meta.meta_diaria_minutos if meta else None, segundos_hoje),
        "semanal": _progresso(meta.meta_semanal_minutos if meta else None, segundos_semana),
        "inicio_semana": segunda.isoformat(),   # data do aluno, como ultimo_dia_estudado
    }


def minutos_estudados_no_dia(id_usuario, dia):
    """Minutos estudados no dia do aluno `dia` (mesma conta da meta diária). Usado pela ofensiva."""
    inicio = datas.inicio_do_dia_utc(dia)
    return sum(segundos for _, segundos in _tempos_de_estudo(id_usuario, inicio, inicio + timedelta(days=1))) // 60


def _tempos_de_estudo(id_usuario, inicio, fim):
    """
    Lista de (instante UTC, segundos) de tudo que conta como tempo estudado
    entre `inicio` e `fim`: sessões concluídas, flashcards e questões.
    """
    sessoes = db.session.query(SessaoEstudo.iniciada_em, SessaoEstudo.concluida_em).filter(
        SessaoEstudo.id_usuario == id_usuario,
        SessaoEstudo.status == StatusSessao.concluida,
        SessaoEstudo.concluida_em >= inicio,
        SessaoEstudo.concluida_em < fim,
    ).all()
    tempos = [(concluida_em, int((concluida_em - iniciada_em).total_seconds())) for iniciada_em, concluida_em in sessoes]

    intervalos = _intervalos_de_sessao(id_usuario, inicio, fim)
    for instante, segundos in _tempos_de_flashcards(id_usuario, inicio, fim) + _tempos_de_questoes(id_usuario, inicio, fim):
        if not any(comeco <= instante <= termino for comeco, termino in intervalos):
            tempos.append((instante, segundos))
    return tempos


def _intervalos_de_sessao(id_usuario, inicio, fim):
    """[início, fim] das sessões concluídas e da em andamento que tocam o período."""
    agora = datas.agora_utc()
    sessoes = db.session.query(SessaoEstudo.iniciada_em, SessaoEstudo.concluida_em).filter(
        SessaoEstudo.id_usuario == id_usuario,
        SessaoEstudo.status.in_([StatusSessao.concluida, StatusSessao.em_andamento]),
        SessaoEstudo.iniciada_em.isnot(None),
        SessaoEstudo.iniciada_em < fim,
    ).all()
    # Em andamento ainda não tem concluida_em: o intervalo vai até agora.
    intervalos = [(iniciada_em, concluida_em or agora) for iniciada_em, concluida_em in sessoes]
    return [(comeco, termino) for comeco, termino in intervalos if termino >= inicio]


def _tempos_de_flashcards(id_usuario, inicio, fim):
    return db.session.query(RevisaoFlashcard.revisado_em, RevisaoFlashcard.tempo_resposta_segundos).join(
        Flashcard, Flashcard.id == RevisaoFlashcard.id_flashcard
    ).join(
        Assunto, Assunto.id == Flashcard.id_assunto
    ).join(
        Materia, Materia.id == Assunto.materias_id
    ).filter(
        Materia.usuario_id == id_usuario,
        RevisaoFlashcard.tempo_resposta_segundos.isnot(None),
        RevisaoFlashcard.revisado_em >= inicio,
        RevisaoFlashcard.revisado_em < fim,
    ).all()


def _tempos_de_questoes(id_usuario, inicio, fim):
    # Uma linha por tentativa: a soma do tempo das questões, no instante do envio.
    linhas = db.session.query(
        TentativaQuestionario.concluido_em, db.func.sum(RespostaQuestionario.tempo_resposta_segundos)
    ).join(
        RespostaQuestionario, RespostaQuestionario.id_tentativa == TentativaQuestionario.id
    ).filter(
        TentativaQuestionario.id_usuario == id_usuario,
        RespostaQuestionario.tempo_resposta_segundos.isnot(None),
        TentativaQuestionario.concluido_em >= inicio,
        TentativaQuestionario.concluido_em < fim,
    ).group_by(TentativaQuestionario.id, TentativaQuestionario.concluido_em).all()
    # No MySQL, SUM de inteiros volta como Decimal.
    return [(concluido_em, int(total)) for concluido_em, total in linhas]


def _faltam(periodo):
    if periodo["meta_minutos"] is None:
        return None
    return max(0, periodo["meta_minutos"] - periodo["minutos_estudados"])


def detalhar_progresso(progresso, hoje):
    """
    Acrescenta ao progresso quanto falta e o ritmo para fechar a semana.
    Regra única de "quanto falta", usada pelo chat com IA e pelas notificações.
    """
    dias_restantes = 7 - hoje.weekday()   # contando hoje; domingo = 1
    faltam_semana = _faltam(progresso["semanal"])
    return {
        **progresso,
        "diaria": {**progresso["diaria"], "faltam_minutos": _faltam(progresso["diaria"])},
        "semanal": {
            **progresso["semanal"],
            "faltam_minutos": faltam_semana,
            "dias_restantes_semana": dias_restantes,
            "minutos_por_dia_para_cumprir": (
                math.ceil(faltam_semana / dias_restantes) if faltam_semana is not None else None
            ),
        },
    }
