"""
GET /sequencia  -> situação da sequência de dias estudando do usuário logado
"""

from flask import Blueprint, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity

from ..services.streak_service import obter_sequencia

sequencia_bp = Blueprint("sequencia", __name__, url_prefix="/sequencia")


@sequencia_bp.get("")
@jwt_required()
def ver_sequencia():
    id_usuario = int(get_jwt_identity())
    return jsonify(obter_sequencia(id_usuario)), 200