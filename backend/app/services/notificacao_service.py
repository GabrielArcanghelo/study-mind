"""
Criação, envio e agendamento de notificações.

FLUXO DE UMA NOTIFICAÇÃO
  1. um job (ou rota) chama criar_e_enviar(...)
  2. a notificação é gravada em `notificacoes` com status "pendente"
  3. enviar_push(...) entrega aos dispositivos do aluno
  4. o status vira "enviada" (ou "falhou") e o histórico fica no banco

NÃO REPETIR: cada notificação automática tem uma `chave` única
(ex.: "sessao:12:lembrete", "sequencia:5:2026-10-09"). Se a chave já existe, o
job simplesmente ignora, então rodar o job de minuto em minuto nunca manda
a mesma mensagem duas vezes.

ENVIO: PUSH_MODO no .env escolhe entre simulado e FCM (ver push_service.py).
Sem dispositivo, a notificação continua "enviada": ela segue visível no app.
Só vira "falhou" se havia dispositivos e todos os envios falharam.

AVISOS DA NOITE (sequência e meta diária), no máximo 2 por aluno:
  20h  sequência em risco (se a meta diária também estiver pendente, UM aviso combinado)
  21h  meta diária pendente, só para quem NÃO recebeu o aviso das 20h
  22h  última chance da sequência (cita a meta, se ainda faltar)
A meta semanal é avisada no sábado às 10h (ou no domingo até as 20h), longe da noite.

Todos os horários são UTC sem fuso, como no resto do projeto.
"""

import math
from datetime import timedelta

from sqlalchemy.exc import IntegrityError

from ..extensions import db
from ..models import (
    Dispositivo, MetaEstudo, Notificacao, StatusNotificacao, SessaoEstudo, StatusSessao, SequenciaEstudo,
)
from . import mensagens_notificacao as msg, push_service
from .metas_service import detalhar_progresso, obter_progresso_metas
from .streak_service import REGRA_META_DIARIA, regra_da_sequencia
from ..utils import datas

MINUTOS_LEMBRETE_ANTES = 10      # lembrete X minutos antes da sessão
MINUTOS_PARA_CONSIDERAR_ATRASO = 5
HORA_AVISO_SEQUENCIA = 20        # a partir das 20h (horário local) avisa risco
HORA_AVISO_META_DIARIA = 21      # a partir das 21h avisa meta diária pendente
HORA_ULTIMA_CHANCE = 22          # a partir das 22h, cobrança máxima
SABADO, DOMINGO = 5, 6           # date.weekday()
HORA_AVISO_SEMANAL = 10          # sábado a partir das 10h
HORA_LIMITE_SEMANAL_DOMINGO = 20  # no domingo só até as 20h, para não somar com os avisos da noite
PERCENTUAL_LONGE_DA_META = 50    # abaixo disso no fim de semana, a meta semanal está "longe"
JANELA_NOTIFICAR_PERDIDA_MIN = 30  # se o servidor ficou fora do ar, não manda "perdida" atrasada


# ---------------------------------------------------------------------------
# Envio
# ---------------------------------------------------------------------------

def _dados_do_push(notificacao):
    """O que o app precisa para abrir a tela certa. O FCM só aceita textos, sem None."""
    dados = {"id_notificacao": str(notificacao.id), "tipo": notificacao.tipo}
    if notificacao.id_sessao_estudo is not None:
        dados["id_sessao"] = str(notificacao.id_sessao_estudo)
    return dados


def enviar_push(id_usuario, titulo, corpo, dados):
    """
    Entrega a todos os dispositivos do aluno e remove os tokens que o Firebase
    disse que não valem mais. Lança exceção se todos os envios falharem
    (o chamador marca como "falhou").
    """
    tokens = [d.token_fcm for d in Dispositivo.query.filter_by(id_usuario=id_usuario).all()]
    if not push_service.modo_real():
        print(f"[PUSH SIMULADO] usuario={id_usuario} dispositivos={len(tokens)} | {titulo} — {corpo}", flush=True)
        return
    if not tokens:
        return

    resultado = push_service.enviar(tokens, titulo, corpo, dados)
    if resultado.invalidos:
        Dispositivo.query.filter(
            Dispositivo.id_usuario == id_usuario,
            Dispositivo.token_fcm.in_(resultado.invalidos),
        ).delete(synchronize_session=False)
    if resultado.enviados == 0:
        raise push_service.ErroEnvioPush(f"nenhum dos {len(tokens)} envios funcionou")


def criar_e_enviar(id_usuario, tipo, titulo, corpo, chave=None, id_sessao=None):
    """
    Grava e envia uma notificação. Devolve a Notificacao, ou None se a chave
    já existia (notificação duplicada ignorada).
    """
    if chave and Notificacao.query.filter_by(chave=chave).first():
        return None

    notificacao = Notificacao(
        id_usuario=id_usuario,
        id_sessao_estudo=id_sessao,
        tipo=tipo,
        chave=chave,
        titulo=titulo,
        corpo=corpo,
        agendado_para=datas.agora_utc(),
        status=StatusNotificacao.pendente,
    )
    db.session.add(notificacao)

    try:
        # Grava antes de chamar a rede: o banco não fica preso esperando o
        # Firebase e a notificação já aparece no app mesmo se o envio demorar.
        # A UNIQUE da chave protege contra duas execuções simultâneas.
        db.session.commit()
    except IntegrityError:
        db.session.rollback()
        return None

    try:
        enviar_push(id_usuario, titulo, corpo, _dados_do_push(notificacao))
        notificacao.status = StatusNotificacao.enviada
        notificacao.enviado_em = datas.agora_utc()
    except Exception as exc:  # noqa: BLE001 - qualquer falha de envio vira "falhou"
        print(f"[PUSH FALHOU] {exc}", flush=True)
        notificacao.status = StatusNotificacao.falhou

    db.session.commit()
    return notificacao


# ---------------------------------------------------------------------------
# Jobs (rodam periodicamente, ver app/scheduler.py)
# ---------------------------------------------------------------------------

def job_lembretes_sessao():
    """Avisa sessões pendentes que começam nos próximos minutos."""
    agora = datas.agora_utc()
    limite = agora + timedelta(minutes=MINUTOS_LEMBRETE_ANTES)

    sessoes = SessaoEstudo.query.filter(
        SessaoEstudo.status == StatusSessao.pendente,
        SessaoEstudo.imediata.is_(False),  # "Estudar agora" não tem horário a cobrar
        SessaoEstudo.inicio_previsto > agora,
        SessaoEstudo.inicio_previsto <= limite,
    ).all()

    for sessao in sessoes:
        minutos = max(1, math.ceil((sessao.inicio_previsto - agora).total_seconds() / 60))
        titulo, corpo = msg.lembrete_sessao(sessao.titulo, minutos)
        criar_e_enviar(sessao.id_usuario, "lembrete", titulo, corpo,
                       chave=f"sessao:{sessao.id}:lembrete", id_sessao=sessao.id)


def job_sessoes_atrasadas_e_perdidas():
    """
    Sessão pendente que passou do horário: primeiro cobra (atrasada); quando o
    horário previsto de término passa, marca como "perdida".
    """
    agora = datas.agora_utc()

    atrasadas = SessaoEstudo.query.filter(
        SessaoEstudo.status == StatusSessao.pendente,
        SessaoEstudo.imediata.is_(False),
        SessaoEstudo.inicio_previsto <= agora - timedelta(minutes=MINUTOS_PARA_CONSIDERAR_ATRASO),
        SessaoEstudo.fim_previsto > agora,
    ).all()
    for sessao in atrasadas:
        titulo, corpo = msg.sessao_atrasada(sessao.titulo)
        criar_e_enviar(sessao.id_usuario, "atrasada", titulo, corpo,
                       chave=f"sessao:{sessao.id}:atrasada", id_sessao=sessao.id)

    perdidas = SessaoEstudo.query.filter(
        SessaoEstudo.status == StatusSessao.pendente,
        SessaoEstudo.imediata.is_(False),
        SessaoEstudo.fim_previsto <= agora,
    ).all()
    for sessao in perdidas:
        sessao.status = StatusSessao.perdida
        db.session.commit()

        # Se o servidor ficou desligado e a sessão perdeu há horas, marca como
        # perdida em silêncio: uma cobrança velha só irrita.
        if sessao.fim_previsto >= agora - timedelta(minutes=JANELA_NOTIFICAR_PERDIDA_MIN):
            titulo, corpo = msg.sessao_perdida(sessao.titulo)
            criar_e_enviar(sessao.id_usuario, "perdida", titulo, corpo,
                           chave=f"sessao:{sessao.id}:perdida", id_sessao=sessao.id)


def _chave_sequencia(id_usuario, hoje, rodada):
    return f"sequencia:{id_usuario}:{hoje.isoformat()}:{rodada}"


def _tem_sessao_em_andamento(id_usuario):
    return SessaoEstudo.query.filter_by(id_usuario=id_usuario, status=StatusSessao.em_andamento).first() is not None


def _meta_diaria_pendente(id_usuario, hoje):
    """
    Minutos que faltam para a meta diária, ou None quando não há o que cobrar:
    sem meta, meta cumprida ou sessão em andamento (o aluno já está estudando).
    """
    meta = MetaEstudo.query.filter_by(id_usuario=id_usuario).first()
    if meta is None or meta.meta_diaria_minutos is None:
        return None
    if _tem_sessao_em_andamento(id_usuario):
        return None
    progresso = detalhar_progresso(obter_progresso_metas(id_usuario, hoje), hoje)
    return progresso["diaria"]["faltam_minutos"] or None


def job_sequencia_em_risco(agora=None):
    """
    À noite, avisa quem tem sequência ativa e ainda não estudou hoje.
    Duas rodadas: a partir das 20h (aviso) e das 22h (última chance).
    Se a meta diária também estiver pendente, a mensagem cita a meta (sem aviso extra).
    `agora` é o horário do aluno; job_avisos_da_noite passa a sua leitura do relógio.
    """
    # Uma leitura só do relógio: assim "hoje" e "hora" nunca ficam de lados opostos da meia-noite.
    agora = agora or datas.agora_aluno()
    hoje = agora.date()
    hora_local = agora.hour

    if hora_local < HORA_AVISO_SEQUENCIA:
        return

    em_risco = SequenciaEstudo.query.filter(
        SequenciaEstudo.ultimo_dia_estudado == hoje - timedelta(days=1),
        SequenciaEstudo.sequencia_atual > 0,
    ).all()

    for registro in em_risco:
        dias = registro.sequencia_atual
        faltam_meta = _meta_diaria_pendente(registro.id_usuario, hoje)
        # Com meta diária, a sequência depende de BATER a meta: os textos de
        # "revise um flashcard" seriam falsos. Sem faltam_meta, ele está numa sessão.
        tem_meta = regra_da_sequencia(registro.id_usuario) == REGRA_META_DIARIA
        if hora_local >= HORA_ULTIMA_CHANCE:
            titulo, corpo = msg.sequencia_ultima_chance(dias, faltam_meta)
            chave = _chave_sequencia(registro.id_usuario, hoje, "final")
        else:
            if faltam_meta:
                titulo, corpo = msg.sequencia_e_meta(dias, faltam_meta)
            elif tem_meta:
                titulo, corpo = msg.sequencia_em_risco_com_meta(dias)
            else:
                titulo, corpo = msg.sequencia_em_risco(dias)
            chave = _chave_sequencia(registro.id_usuario, hoje, "aviso")

        criar_e_enviar(registro.id_usuario, "sequencia_em_risco", titulo, corpo, chave=chave)


def job_meta_diaria_pendente(agora=None):
    """
    A partir das 21h, avisa quem tem meta diária e ainda não a cumpriu.
    Quem recebeu o aviso de sequência das 20h já foi avisado da meta nele.
    """
    agora = agora or datas.agora_aluno()
    hoje = agora.date()

    if agora.hour < HORA_AVISO_META_DIARIA:
        return

    metas = MetaEstudo.query.filter(MetaEstudo.meta_diaria_minutos.isnot(None)).all()
    for meta in metas:
        if Notificacao.query.filter_by(chave=_chave_sequencia(meta.id_usuario, hoje, "aviso")).first():
            continue
        faltam = _meta_diaria_pendente(meta.id_usuario, hoje)
        if not faltam:
            continue
        titulo, corpo = msg.meta_diaria_pendente(faltam)
        criar_e_enviar(meta.id_usuario, "meta_diaria", titulo, corpo,
                       chave=f"meta:diaria:{meta.id_usuario}:{hoje.isoformat()}")


def job_avisos_da_noite():
    """
    Sequência ANTES da meta diária, com a mesma leitura do relógio. Em jobs
    separados os dois poderiam rodar juntos, e quem ganhou o aviso combinado
    receberia também a meta sozinha.
    """
    agora = datas.agora_aluno()
    job_sequencia_em_risco(agora)
    job_meta_diaria_pendente(agora)


def job_meta_semanal(agora=None):
    """
    Uma vez por semana: no sábado a partir das 10h (ou no domingo até as 20h,
    se o servidor ficou fora no sábado), avisa quem está abaixo de 50% da meta.
    """
    agora = agora or datas.agora_aluno()
    hoje = agora.date()

    no_sabado = hoje.weekday() == SABADO and agora.hour >= HORA_AVISO_SEMANAL
    no_domingo = hoje.weekday() == DOMINGO and agora.hour < HORA_LIMITE_SEMANAL_DOMINGO
    if not (no_sabado or no_domingo):
        return

    segunda = hoje - timedelta(days=hoje.weekday())
    metas = MetaEstudo.query.filter(MetaEstudo.meta_semanal_minutos.isnot(None)).all()
    for meta in metas:
        if _tem_sessao_em_andamento(meta.id_usuario):
            continue
        semanal = detalhar_progresso(obter_progresso_metas(meta.id_usuario, hoje), hoje)["semanal"]
        if semanal["percentual"] >= PERCENTUAL_LONGE_DA_META:
            continue
        titulo, corpo = msg.meta_semanal_longe(
            semanal["minutos_estudados"], semanal["meta_minutos"],
            semanal["faltam_minutos"], semanal["minutos_por_dia_para_cumprir"],
        )
        criar_e_enviar(meta.id_usuario, "meta_semanal", titulo, corpo,
                       chave=f"meta:semanal:{meta.id_usuario}:{segunda.isoformat()}")