"""
Cota individual de uso da IA, contada por aluno no "dia do aluno" (UTC-3).

Todas as rotas de IA (chat, PDF, gerar flashcards e gerar questionário) dividem
o mesmo contador (tabela uso_ia) e o mesmo limite (LIMITE_DIARIO_IA): todas
gastam a mesma cota do Gemini, que é do projeto inteiro e não de cada aluno.
É este contador que impede um aluno de esgotar a IA para os outros.

Como a contagem funciona (`uso_da_ia`):
1. RESERVA antes de chamar o Gemini, com um UPDATE condicional
   ("soma 1 só se ainda estiver abaixo do limite"). O banco executa esse UPDATE
   de forma atômica: duas requisições simultâneas com 29 usos não passam as
   duas, só uma. A reserva é gravada na hora, para não deixar uma transação
   aberta durante os até 100 s que a IA pode levar.
2. Se a IA falhar (ou qualquer erro acontecer), o uso é DEVOLVIDO: falha da IA
   não gasta a cota do aluno.
3. Se der certo, os tokens gastos são somados ao dia, para estimar o custo.
"""

from contextlib import contextmanager
from dataclasses import dataclass
from datetime import date

from flask import current_app
from sqlalchemy import func, select, update
from sqlalchemy.exc import IntegrityError

from ..extensions import db
from ..models import UsoIA
from ..utils.datas import hoje_aluno
from .gemini_service import medir_tokens

MENSAGEM_LIMITE_DIARIO = "Você atingiu o limite de {limite} usos da IA por dia. Volte amanhã!"
# Teto global do servidor (soma de todos os alunos), ligado por LIMITE_GLOBAL_DIARIO_IA.
MENSAGEM_LIMITE_GLOBAL = (
    "A IA do Study Mind atingiu o limite de uso de hoje. Tente novamente mais tarde."
)


class LimiteIAAtingido(Exception):
    """
    Levantada quando o aluno (429) ou o servidor inteiro (503) não pode usar a
    IA agora. O tratador em erros.py transforma em {"erro": mensagem}.
    """

    def __init__(self, mensagem: str, status: int):
        super().__init__(mensagem)
        self.mensagem = mensagem
        self.status = status


@dataclass
class Reserva:
    id_usuario: int
    # O dia em que o uso foi reservado. A devolução usa este dia, e não o
    # "hoje" da hora da falha: uma requisição que atravessa a meia-noite
    # devolve o uso ao dia certo.
    data: date
    # Usos do aluno no dia, já contando este. Vai na resposta ("uso").
    usos: int


def limite_diario() -> int:
    return current_app.config["LIMITE_DIARIO_IA"]


def mensagem_limite_diario() -> str:
    return MENSAGEM_LIMITE_DIARIO.format(limite=limite_diario())


def uso_de_hoje(id_usuario):
    registro = UsoIA.query.filter_by(id_usuario=id_usuario, data=hoje_aluno()).first()
    return registro.total_requisicoes if registro else 0


def _garantir_registro_do_dia(id_usuario, dia):
    """Cria a linha (aluno, dia) com 0 usos, se ainda não existir."""
    if UsoIA.query.filter_by(id_usuario=id_usuario, data=dia).first():
        return
    db.session.add(UsoIA(id_usuario=id_usuario, data=dia, total_requisicoes=0, tokens_utilizados=0))
    try:
        db.session.commit()
    except IntegrityError:
        # Outra requisição do mesmo aluno criou a linha ao mesmo tempo
        # (a restrição única uq_uso_ia_usuario_data barrou a segunda): tudo bem.
        db.session.rollback()


def _verificar_limite_global(dia):
    teto = current_app.config.get("LIMITE_GLOBAL_DIARIO_IA")
    if not teto:
        return
    total = db.session.execute(
        select(func.coalesce(func.sum(UsoIA.total_requisicoes), 0)).where(UsoIA.data == dia)
    ).scalar_one()
    if total >= teto:
        raise LimiteIAAtingido(MENSAGEM_LIMITE_GLOBAL, 503)


def reservar_uso(id_usuario) -> Reserva:
    """Reserva 1 uso do aluno hoje, ou levanta LimiteIAAtingido. Faz commit."""
    dia = hoje_aluno()
    _verificar_limite_global(dia)
    _garantir_registro_do_dia(id_usuario, dia)

    resultado = db.session.execute(
        update(UsoIA)
        .where(
            UsoIA.id_usuario == id_usuario,
            UsoIA.data == dia,
            UsoIA.total_requisicoes < limite_diario(),
        )
        .values(total_requisicoes=UsoIA.total_requisicoes + 1)
    )
    db.session.commit()
    if resultado.rowcount != 1:
        raise LimiteIAAtingido(mensagem_limite_diario(), 429)

    usos = db.session.execute(
        select(UsoIA.total_requisicoes).where(UsoIA.id_usuario == id_usuario, UsoIA.data == dia)
    ).scalar_one()
    return Reserva(id_usuario=id_usuario, data=dia, usos=usos)


def _filtro(reserva: Reserva):
    return (UsoIA.id_usuario == reserva.id_usuario, UsoIA.data == reserva.data)


def devolver_uso(reserva: Reserva):
    """Desfaz a reserva (a IA falhou). Faz commit."""
    db.session.execute(
        update(UsoIA)
        .where(*_filtro(reserva), UsoIA.total_requisicoes > 0)
        .values(total_requisicoes=UsoIA.total_requisicoes - 1)
    )
    db.session.commit()


def somar_tokens(reserva: Reserva, tokens: int):
    """Soma os tokens gastos ao dia da reserva. Faz commit."""
    if not tokens:
        return
    db.session.execute(
        update(UsoIA).where(*_filtro(reserva)).values(tokens_utilizados=UsoIA.tokens_utilizados + tokens)
    )
    db.session.commit()


@contextmanager
def uso_da_ia(id_usuario):
    """
    Envolve o trabalho da IA numa rota:

        with uso_da_ia(id_usuario) as reserva:
            ...chama o Gemini e salva o resultado...

    Reserva o uso na entrada (ou levanta LimiteIAAtingido, sem chamar a IA).
    Se qualquer exceção sair do bloco (ErroGeracaoIA, erro do banco...), desfaz
    o que não foi gravado, devolve o uso e deixa a exceção seguir para a rota.
    Se o bloco terminar bem, soma os tokens de todas as chamadas ao Gemini
    feitas dentro dele.
    """
    reserva = reservar_uso(id_usuario)
    try:
        with medir_tokens() as medidor:
            yield reserva
    except BaseException:
        db.session.rollback()
        devolver_uso(reserva)
        raise
    somar_tokens(reserva, medidor.total)
