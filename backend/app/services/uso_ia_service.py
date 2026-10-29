"""
Limite diário de uso da IA, contado por aluno no "dia do aluno" (UTC-3).

O chat e a leitura de PDF dividem o mesmo contador (tabela uso_ia) e o mesmo
limite (LIMITE_DIARIO_IA): os dois gastam a cota do Gemini. Só usos que a IA
concluiu com sucesso são contados; uma falha (502) não gasta o limite do aluno.
"""

from ..extensions import db
from ..models import UsoIA
from ..utils.datas import hoje_aluno


def uso_de_hoje(id_usuario):
    registro = UsoIA.query.filter_by(id_usuario=id_usuario, data=hoje_aluno()).first()
    return registro.total_requisicoes if registro else 0


def registrar_uso(id_usuario, tokens):
    """Soma 1 uso (e os tokens gastos) ao dia de hoje. Quem chama faz o commit."""
    hoje = hoje_aluno()
    registro = UsoIA.query.filter_by(id_usuario=id_usuario, data=hoje).first()
    if registro is None:
        registro = UsoIA(id_usuario=id_usuario, data=hoje, total_requisicoes=0, tokens_utilizados=0)
        db.session.add(registro)
    registro.total_requisicoes = (registro.total_requisicoes or 0) + 1
    registro.tokens_utilizados = (registro.tokens_utilizados or 0) + (tokens or 0)
