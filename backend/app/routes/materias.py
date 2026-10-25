"""
CRUD de matérias. Todas as rotas exigem token JWT (@jwt_required()) — o
usuário dono de cada matéria é sempre o que está logado, nunca um valor
vindo do corpo da requisição (isso evitaria, por exemplo, alguém mandar
"id_usuario": 1 e mexer na conta de outra pessoa).
"""

from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity

from ..extensions import db
from ..models import Materia
from ..utils.validacao import (
    FORMATO_COR,
    LIMITE_COR_MATERIA,
    LIMITE_NOME_MATERIA,
    Campo,
    ler_corpo_json,
    validar_campos,
)

materias_bp = Blueprint("materias", __name__, url_prefix="/materias")

CAMPOS_MATERIA = [
    Campo("nome", limite=LIMITE_NOME_MATERIA),
    Campo(
        "cor",
        obrigatorio=False,
        limite=LIMITE_COR_MATERIA,
        formato=FORMATO_COR,
        formato_esperado="#RRGGBB",
    ),
]


@materias_bp.post("")
@jwt_required()
def criar_materia():
    id_usuario = int(get_jwt_identity())

    dados, erro = ler_corpo_json(request)
    if erro:
        return jsonify({"erro": erro}), 400

    valores, erro = validar_campos(dados, CAMPOS_MATERIA)
    if erro:
        return jsonify({"erro": erro}), 400

    materia = Materia(
        usuario_id=id_usuario,
        nome=valores["nome"],
        cor=valores["cor"],  # opcional, pode ser None
    )

    db.session.add(materia)
    db.session.commit()

    return jsonify({"id": materia.id, "nome": materia.nome, "cor": materia.cor}), 201


@materias_bp.get("")
@jwt_required()
def listar_materias():
    id_usuario = int(get_jwt_identity())

    # Filtra só as matérias do usuário logado — nunca Materia.query.all()
    materias = Materia.query.filter_by(usuario_id=id_usuario).all()

    return jsonify([
        {"id": m.id, "nome": m.nome, "cor": m.cor} for m in materias
    ]), 200


@materias_bp.get("/<int:id_materia>")
@jwt_required()
def obter_materia(id_materia):
    id_usuario = int(get_jwt_identity())

    materia = Materia.query.filter_by(id=id_materia, usuario_id=id_usuario).first()

    # Devolvemos 404 tanto se a matéria não existe quanto se existe mas é
    # de outro usuário — de propósito, pra não revelar que o id pertence
    # a outra conta.
    if not materia:
        return jsonify({"erro": "Matéria não encontrada."}), 404

    return jsonify({"id": materia.id, "nome": materia.nome, "cor": materia.cor}), 200


@materias_bp.put("/<int:id_materia>")
@jwt_required()
def atualizar_materia(id_materia):
    id_usuario = int(get_jwt_identity())

    materia = Materia.query.filter_by(id=id_materia, usuario_id=id_usuario).first()
    if not materia:
        return jsonify({"erro": "Matéria não encontrada."}), 404

    dados, erro = ler_corpo_json(request)
    if erro:
        return jsonify({"erro": erro}), 400

    # PUT parcial: só valida (e altera) o que veio no JSON.
    valores, erro = validar_campos(dados, CAMPOS_MATERIA, parcial=True)
    if erro:
        return jsonify({"erro": erro}), 400

    if "nome" in valores:
        materia.nome = valores["nome"]
    if "cor" in valores:
        materia.cor = valores["cor"]

    db.session.commit()

    return jsonify({"id": materia.id, "nome": materia.nome, "cor": materia.cor}), 200


@materias_bp.delete("/<int:id_materia>")
@jwt_required()
def deletar_materia(id_materia):
    id_usuario = int(get_jwt_identity())

    materia = Materia.query.filter_by(id=id_materia, usuario_id=id_usuario).first()
    if not materia:
        return jsonify({"erro": "Matéria não encontrada."}), 404

    db.session.delete(materia)  # cascade cuida de apagar os assuntos dessa matéria junto
    db.session.commit()

    return "", 204
