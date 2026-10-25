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

ENVIO: por enquanto SIMULADO (imprime no console). Para ligar o Firebase,
só a função enviar_push precisa mudar — o resto do sistema continua igual.

Todos os horários são UTC sem fuso, como no resto do projeto.
"""

import math
from datetime import datetime, timedelta

from sqlalchemy.exc import IntegrityError

from ..extensions import db
from ..models import (
    Dispositivo, Notificacao, StatusNotificacao, SessaoEstudo, StatusSessao, SequenciaEstudo,
)
from . import mensagens_notificacao as msg
from ..utils.datas import agora_aluno

MINUTOS_LEMBRETE_ANTES = 10      # lembrete X minutos antes da sessão
MINUTOS_PARA_CONSIDERAR_ATRASO = 5
HORA_AVISO_SEQUENCIA = 20        # a partir das 20h (horário local) avisa risco
HORA_ULTIMA_CHANCE = 22          # a partir das 22h, cobrança máxima
JANELA_NOTIFICAR_PERDIDA_MIN = 30  # se o servidor ficou fora do ar, não manda "perdida" atrasada


# ---------------------------------------------------------------------------
# Envio
# ---------------------------------------------------------------------------

def enviar_push(id_usuario, titulo, corpo):
    """
    ENVIO SIMULADO. Troque o corpo desta função pelo envio real via Firebase
    Cloud Messaging quando as credenciais estiverem configuradas.
    Deve lançar exceção se o envio falhar (o chamador marca como "falhou").
    """
    tokens = [d.token_fcm for d in Dispositivo.query.filter_by(id_usuario=id_usuario).all()]
    print(f"[PUSH SIMULADO] usuario={id_usuario} dispositivos={len(tokens)} | {titulo} — {corpo}", flush=True)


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
        agendado_para=datetime.utcnow(),
        status=StatusNotificacao.pendente,
    )
    db.session.add(notificacao)

    try:
        db.session.flush()  # a UNIQUE da chave protege contra duas execuções simultâneas
    except IntegrityError:
        db.session.rollback()
        return None

    try:
        enviar_push(id_usuario, titulo, corpo)
        notificacao.status = StatusNotificacao.enviada
        notificacao.enviado_em = datetime.utcnow()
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
    agora = datetime.utcnow()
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
    agora = datetime.utcnow()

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


def job_sequencia_em_risco():
    """
    À noite, avisa quem tem sequência ativa e ainda não estudou hoje.
    Duas rodadas: a partir das 20h (aviso) e das 22h (última chance).
    """
    # Uma leitura só do relógio: assim "hoje" e "hora" nunca ficam de lados opostos da meia-noite.
    agora = agora_aluno()
    hoje = agora.date()
    hora_local = agora.hour

    if hora_local < HORA_AVISO_SEQUENCIA:
        return

    em_risco = SequenciaEstudo.query.filter(
        SequenciaEstudo.ultimo_dia_estudado == hoje - timedelta(days=1),
        SequenciaEstudo.sequencia_atual > 0,
    ).all()

    for registro in em_risco:
        if hora_local >= HORA_ULTIMA_CHANCE:
            titulo, corpo = msg.sequencia_ultima_chance(registro.sequencia_atual)
            chave = f"sequencia:{registro.id_usuario}:{hoje.isoformat()}:final"
        else:
            titulo, corpo = msg.sequencia_em_risco(registro.sequencia_atual)
            chave = f"sequencia:{registro.id_usuario}:{hoje.isoformat()}:aviso"

        criar_e_enviar(registro.id_usuario, "sequencia_em_risco", titulo, corpo, chave=chave)