"""
Sequência de dias estudando (streak).

QUANDO O DIA CONTA (verificar_dia):
  - Aluno COM meta diária: quando o tempo estudado no dia chega à meta. O tempo
    é o mesmo da meta (metas_service): sessões concluídas + flashcards + questões.
  - Aluno SEM meta diária: qualquer atividade (concluir sessão, revisar flashcard
    ou responder questionário), a regra de antes das metas.
Um dia que já contou não é descontado depois (ex.: o aluno aumenta a meta à
noite), porque não guardamos o histórico das metas.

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
from ..models import MetaEstudo, SequenciaEstudo
from ..utils.datas import hoje_aluno
from .metas_service import minutos_estudados_no_dia

REGRA_META_DIARIA = "meta_diaria"
REGRA_ATIVIDADE = "atividade"


def _meta_diaria(id_usuario):
    meta = MetaEstudo.query.filter_by(id_usuario=id_usuario).first()
    return meta.meta_diaria_minutos if meta else None


def regra_da_sequencia(id_usuario):
    """Qual regra vale para o aluno hoje: bater a meta diária ou só estudar."""
    return REGRA_ATIVIDADE if _meta_diaria(id_usuario) is None else REGRA_META_DIARIA


def verificar_dia(id_usuario, dia=None):
    """
    Chamada depois de uma atividade de estudo (flashcard, questionário, sessão).
    Conta o dia na sequência se a regra do aluno foi cumprida. NÃO faz commit.
    """
    dia = dia or hoje_aluno()
    meta = _meta_diaria(id_usuario)
    if meta is None or minutos_estudados_no_dia(id_usuario, dia) >= meta:
        registrar_atividade(id_usuario, dia)


def verificar_meta_de_hoje(id_usuario):
    """
    Sem atividade nova, mas o tempo do dia ou a meta mudou (meta alterada, sessão
    cancelada). Só conta o dia se HÁ meta e ela foi batida. NÃO faz commit.
    """
    hoje = hoje_aluno()
    meta = _meta_diaria(id_usuario)
    if meta is not None and minutos_estudados_no_dia(id_usuario, hoje) >= meta:
        registrar_atividade(id_usuario, hoje)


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
    # "estudou_hoje" quer dizer "o dia de hoje já contou", pela regra do aluno.
    regra = regra_da_sequencia(id_usuario)

    if registro is None or registro.ultimo_dia_estudado is None:
        return {
            "sequencia_atual": 0,
            "maior_sequencia": 0,
            "ultimo_dia_estudado": None,
            "estudou_hoje": False,
            "em_risco": False,
            "regra": regra,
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
        "regra": regra,
    }