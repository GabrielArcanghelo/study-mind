"""
Metas de estudo do usuário logado (em minutos).

GET /metas  -> metas atuais e progresso de hoje e da semana
PUT /metas  -> define, altera ou remove (null) as metas; campo ausente não muda
"""

from flask import Blueprint, jsonify, request
from flask_jwt_extended import jwt_required, get_jwt_identity

from ..services.metas_service import definir_metas, obter_progresso_metas, validar_metas
from ..utils.validacao import ler_corpo_json

metas_bp = Blueprint("metas", __name__, url_prefix="/metas")


@metas_bp.get("")
@jwt_required()
def ver_metas():
    return jsonify(obter_progresso_metas(int(get_jwt_identity()))), 200


@metas_bp.put("")
@jwt_required()
def salvar_metas():
    id_usuario = int(get_jwt_identity())
    dados, erro = ler_corpo_json(request)
    if erro:
        return jsonify({"erro": erro}), 400
    valores, erro = validar_metas(dados)
    if erro:
        return jsonify({"erro": erro}), 400
    definir_metas(id_usuario, valores)
    return jsonify(obter_progresso_metas(id_usuario)), 200
