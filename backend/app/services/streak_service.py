"""
Sequência de dias estudando (streak).

REGRA ÚNICA: conta como "estudou no dia" qualquer uma destas atividades:
  - concluir uma sessão de estudo
  - revisar um flashcard
  - responder um questionário

O "dia" é o dia no horário LOCAL do aluno, não em UTC. Sem isso, quem estuda
às 22h (01h UTC do dia seguinte) teria o estudo contado no dia errado.
O cálculo fica em utils/datas.py (UTC-3 fixo). Se o app for usado em outros
fusos, o ideal é guardar o fuso no cadastro do usuário.

A sequência gravada no banco é a do último dia estudado. Se o aluno ficou
mais de um dia sem estudar, a sequência efetiva é ZERO — isso é calculado na
LEITURA (obter_sequencia), pelo mesmo motivo do decaimento do coeficiente:
o tempo passa mesmo quando ninguém faz requisição.
"""

from datetime import timedelta

from ..extensions import db
from ..models import SequenciaEstudo
from ..utils.datas import hoje_aluno


def registrar_atividade(id_usuario, dia=None):
    """
    Marca que o aluno estudou hoje e atualiza a sequência.
    `dia` é o dia do aluno em que a atividade aconteceu (padrão: hoje). A
    sessão de estudo informa o dia do seu concluida_em, que pode ser ontem.
    NÃO faz commit: quem chama já está numa transação e commita no final.
    Chamar várias vezes no mesmo dia não altera nada além da primeira.
    """
    dia = dia or hoje_aluno()

    registro = SequenciaEstudo.query.filter_by(id_usuario=id_usuario).first()
    if registro is None:
        registro = SequenciaEstudo(id_usuario=id_usuario, sequencia_atual=0, maior_sequencia=0)
        db.session.add(registro)

    ultimo = registro.ultimo_dia_estudado

    if ultimo is not None and dia <= ultimo:
        # Atividade retroativa (ex.: sessão que terminou às 23h59 e foi concluída
        # depois de outra atividade já registrada hoje). Sem histórico dia a dia,
        # só dá para estender a sequência pelo dia anterior ao início dela.
        inicio_sequencia = ultimo - timedelta(days=max(registro.sequencia_atual, 1) - 1)
        if dia == inicio_sequencia - timedelta(days=1):
            registro.sequencia_atual = max(registro.sequencia_atual, 1) + 1
            registro.maior_sequencia = max(registro.maior_sequencia or 0, registro.sequencia_atual)
        return registro

    if ultimo == dia - timedelta(days=1):
        registro.sequencia_atual = (registro.sequencia_atual or 0) + 1   # continuou a sequência
    else:
        registro.sequencia_atual = 1                                      # primeira vez ou quebrou

    registro.maior_sequencia = max(registro.maior_sequencia or 0, registro.sequencia_atual)
    registro.ultimo_dia_estudado = dia
    return registro


def obter_sequencia(id_usuario):
    """Situação atual da sequência, já considerando dias sem estudar."""
    hoje = hoje_aluno()
    registro = SequenciaEstudo.query.filter_by(id_usuario=id_usuario).first()

    if registro is None or registro.ultimo_dia_estudado is None:
        return {
            "sequencia_atual": 0,
            "maior_sequencia": 0,
            "ultimo_dia_estudado": None,
            "estudou_hoje": False,
            "em_risco": False,
        }

    ultimo = registro.ultimo_dia_estudado
    estudou_hoje = ultimo == hoje
    ainda_valida = ultimo >= hoje - timedelta(days=1)   # hoje ou ontem

    return {
        "sequencia_atual": registro.sequencia_atual if ainda_valida else 0,
        "maior_sequencia": registro.maior_sequencia,
        "ultimo_dia_estudado": ultimo.isoformat(),
        "estudou_hoje": estudou_hoje,
        # Em risco: tem sequência ativa, mas ainda não estudou hoje. É o gatilho
        # das notificações "você vai perder sua sequência!".
        "em_risco": ainda_valida and not estudou_hoje and registro.sequencia_atual > 0,
    }