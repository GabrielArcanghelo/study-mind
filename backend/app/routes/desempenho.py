"""
Desempenho × tempo de resposta (Bloco 16).

GET /desempenho?semanas=8&materia=3&tipo=questoes&dificuldade=nao_informada
    -> taxa de acerto por faixa de tempo e, por semana, taxa de acerto e
       tempo típico (mediana). Todos os parâmetros são opcionais.
"""

from flask import Blueprint, jsonify, request
from flask_jwt_extended import jwt_required, get_jwt_identity

from ..models import Materia
from ..services.desempenho_service import calcular_desempenho, ler_filtros

desempenho_bp = Blueprint("desempenho", __name__, url_prefix="/desempenho")


@desempenho_bp.get("")
@jwt_required()
def ver_desempenho():
    id_usuario = int(get_jwt_identity())

    filtros, erro = ler_filtros(request.args)
    if erro:
        return jsonify({"erro": erro}), 400

    if filtros["materia"] is not None and not Materia.query.filter_by(
        id=filtros["materia"], usuario_id=id_usuario
    ).first():
        return jsonify({"erro": "Matéria não encontrada."}), 404

    return jsonify(calcular_desempenho(id_usuario, filtros)), 200
