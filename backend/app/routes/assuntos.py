"""
CRUD de assuntos. Diferente de matéria, aqui a posse não é direta —
um assunto pertence a uma matéria, que pertence a um usuário. Por isso,
toda checagem de propriedade passa primeiro pela matéria.
"""

from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity

from ..extensions import db
from ..models import Materia, Assunto
from ..utils.validacao import (
    LIMITE_BYTES_TEXT,
    LIMITE_NOME_ASSUNTO,
    Campo,
    ler_corpo_json,
    validar_campos,
)

assuntos_bp = Blueprint("assuntos", __name__, url_prefix="/materias/<int:materias_id>/assuntos")

CAMPOS_ASSUNTO = [
    Campo("nome", limite=LIMITE_NOME_ASSUNTO),
    Campo("descricao", obrigatorio=False, limite_bytes=LIMITE_BYTES_TEXT),
]


def _buscar_materia_do_usuario(materias_id, usuario_id):
    """Confirma que a matéria existe e pertence ao usuário logado. Reaproveitada em todas as rotas abaixo."""
    return Materia.query.filter_by(id=materias_id, usuario_id=usuario_id).first()


@assuntos_bp.post("")
@jwt_required()
def criar_assunto(materias_id):
    usuario_id = int(get_jwt_identity())

    materia = _buscar_materia_do_usuario(materias_id, usuario_id)
    if not materia:
        return jsonify({"erro": "Matéria não encontrada."}), 404

    dados, erro = ler_corpo_json(request)
    if erro:
        return jsonify({"erro": erro}), 400

    valores, erro = validar_campos(dados, CAMPOS_ASSUNTO)
    if erro:
        return jsonify({"erro": erro}), 400

    assunto = Assunto(
        materias_id=materias_id,
        nome=valores["nome"],
        descricao=valores["descricao"],
    )

    db.session.add(assunto)
    db.session.commit()

    return jsonify({"id": assunto.id, "nome": assunto.nome, "descricao": assunto.descricao}), 201


@assuntos_bp.get("")
@jwt_required()
def listar_assuntos(materias_id):
    usuario_id = int(get_jwt_identity())

    materia = _buscar_materia_do_usuario(materias_id, usuario_id)
    if not materia:
        return jsonify({"erro": "Matéria não encontrada."}), 404

    return jsonify([
        {"id": a.id, "nome": a.nome, "descricao": a.descricao} for a in materia.assuntos
    ]), 200


@assuntos_bp.put("/<int:id_assunto>")
@jwt_required()
def atualizar_assunto(materias_id, id_assunto):
    usuario_id = int(get_jwt_identity())

    materia = _buscar_materia_do_usuario(materias_id, usuario_id)
    if not materia:
        return jsonify({"erro": "Matéria não encontrada."}), 404

    assunto = Assunto.query.filter_by(id=id_assunto, materias_id=materias_id).first()
    if not assunto:
        return jsonify({"erro": "Assunto não encontrado."}), 404

    dados, erro = ler_corpo_json(request)
    if erro:
        return jsonify({"erro": erro}), 400

    # PUT parcial: só valida (e altera) o que veio no JSON.
    valores, erro = validar_campos(dados, CAMPOS_ASSUNTO, parcial=True)
    if erro:
        return jsonify({"erro": erro}), 400

    if "nome" in valores:
        assunto.nome = valores["nome"]
    if "descricao" in valores:
        assunto.descricao = valores["descricao"]

    db.session.commit()

    return jsonify({"id": assunto.id, "nome": assunto.nome, "descricao": assunto.descricao}), 200


@assuntos_bp.delete("/<int:id_assunto>")
@jwt_required()
def deletar_assunto(materias_id, id_assunto):
    usuario_id = int(get_jwt_identity())

    materia = _buscar_materia_do_usuario(materias_id, usuario_id)
    if not materia:
        return jsonify({"erro": "Matéria não encontrada."}), 404

    assunto = Assunto.query.filter_by(id=id_assunto, materias_id=materias_id).first()
    if not assunto:
        return jsonify({"erro": "Assunto não encontrado."}), 404

    db.session.delete(assunto)
    db.session.commit()

    return "", 204
