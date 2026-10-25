"""
Datas do "dia do aluno". Tudo no banco é UTC sem fuso; o dia do aluno é UTC-3 fixo
(o Brasil não tem horário de verão). Este é o único lugar do back-end que conhece esse fuso.
"""

from datetime import datetime, time, timedelta, timezone

FUSO_ALUNO = timedelta(hours=-3)


def agora_utc():
    """
    Relógio único do sistema, em UTC e sem fuso (mesmo formato das colunas do banco).
    Os testes substituem esta função para simular horários.
    """
    return datetime.now(timezone.utc).replace(tzinfo=None)


def para_horario_aluno(dt_utc):
    """Converte um datetime UTC (sem fuso, como vem do banco) para o horário do aluno."""
    return dt_utc + FUSO_ALUNO


def agora_aluno():
    return para_horario_aluno(agora_utc())


def hoje_aluno():
    return agora_aluno().date()


def inicio_do_dia_utc(dia):
    """00h00 do dia do aluno `dia`, em UTC sem fuso (ex.: 13/10 → 13/10 03h00)."""
    return datetime.combine(dia, time()) - FUSO_ALUNO
