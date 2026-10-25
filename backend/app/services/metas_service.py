"""
Metas de estudo em minutos (US05, US08, RN04).

Só conta o tempo de sessões CONCLUÍDAS (concluida_em − iniciada_em, já limitado
à duração planejada em concluir_sessao). Os minutos entram no dia do aluno
(UTC-3) do concluida_em, a mesma regra da sequência. A semana começa na segunda.
Guardamos só a meta atual: mudar a meta no meio da semana recalcula o percentual
com o valor novo.
"""

import math
from datetime import timedelta

from ..extensions import db
from ..models import MetaEstudo, SessaoEstudo, StatusSessao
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

    # Uma consulta para a semana inteira; o dia de hoje é um recorte dela.
    sessoes = db.session.query(SessaoEstudo.iniciada_em, SessaoEstudo.concluida_em).filter(
        SessaoEstudo.id_usuario == id_usuario,
        SessaoEstudo.status == StatusSessao.concluida,
        SessaoEstudo.concluida_em >= inicio_semana,
        SessaoEstudo.concluida_em < inicio_semana + timedelta(days=7),
    ).all()

    segundos_semana = segundos_hoje = 0
    for iniciada_em, concluida_em in sessoes:
        segundos = int((concluida_em - iniciada_em).total_seconds())
        segundos_semana += segundos
        if inicio_hoje <= concluida_em < inicio_hoje + timedelta(days=1):
            segundos_hoje += segundos

    meta = MetaEstudo.query.filter_by(id_usuario=id_usuario).first()
    return {
        "diaria": _progresso(meta.meta_diaria_minutos if meta else None, segundos_hoje),
        "semanal": _progresso(meta.meta_semanal_minutos if meta else None, segundos_semana),
        "inicio_semana": segunda.isoformat(),   # data do aluno, como ultimo_dia_estudado
    }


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
