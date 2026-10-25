"""
CRUD de anotações. Diferente de flashcards/questionários, aqui a criação
é manual (o aluno escreve) — daí o campo origem já nascer como 'usuario'.
O mesmo campo já deixa o schema preparado para, no futuro, anotações
geradas via IA (resumos pedidos no chat livre) conviverem na mesma tabela.

POST   /materias/<id_materia>/assuntos/<id_assunto>/anotacoes            -> cria uma anotação
GET    /materias/<id_materia>/assuntos/<id_assunto>/anotacoes            -> lista anotações do assunto
GET    /anotacoes/<id_anotacao>                                          -> detalhe de uma anotação
PUT    /anotacoes/<id_anotacao>                                          -> edita título/conteúdo
DELETE /anotacoes/<id_anotacao>                                          -> apaga
"""

from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity

from ..extensions import db
from ..models import Materia, Assunto, Anotacao, OrigemAnotacao
from ..utils.validacao import (
    LIMITE_BYTES_TEXT,
    LIMITE_TITULO_ANOTACAO,
    Campo,
    ler_corpo_json,
    validar_campos,
)

anotacoes_bp = Blueprint(
    "anotacoes", __name__, url_prefix="/materias/<int:id_materia>/assuntos/<int:id_assunto>/anotacoes"
)

# Rotas de detalhe/edição/exclusão não dependem de materia/assunto na URL —
# a própria anotação já sabe a qual assunto pertence.
anotacoes_soltas_bp = Blueprint("anotacoes_soltas", __name__, url_prefix="/anotacoes")

# O conteúdo é salvo como foi enviado (aparar=False): espaços e recuos no
# início das linhas podem ser intencionais (listas, código).
CAMPOS_ANOTACAO = [
    Campo("titulo", limite=LIMITE_TITULO_ANOTACAO),
    Campo("conteudo", limite_bytes=LIMITE_BYTES_TEXT, aparar=False),
]


def _buscar_assunto_do_usuario(id_materia, id_assunto, id_usuario):
    return (
        Assunto.query
        .join(Materia, Assunto.materias_id == Materia.id)
        .filter(Assunto.id == id_assunto, Materia.id == id_materia, Materia.usuario_id == id_usuario)
        .first()
    )


def _buscar_anotacao_do_usuario(id_anotacao, id_usuario):
    return (
        Anotacao.query
        .join(Assunto, Anotacao.id_assunto == Assunto.id)
        .join(Materia, Assunto.materias_id == Materia.id)
        .filter(Anotacao.id == id_anotacao, Materia.usuario_id == id_usuario)
        .first()
    )


@anotacoes_bp.post("")
@jwt_required()
def criar_anotacao(id_materia, id_assunto):
    id_usuario = int(get_jwt_identity())

    assunto = _buscar_assunto_do_usuario(id_materia, id_assunto, id_usuario)
    if not assunto:
        return jsonify({"erro": "Assunto não encontrado."}), 404

    dados, erro = ler_corpo_json(request)
    if erro:
        return jsonify({"erro": erro}), 400

    valores, erro = validar_campos(dados, CAMPOS_ANOTACAO)
    if erro:
        return jsonify({"erro": erro}), 400

    anotacao = Anotacao(
        id_assunto=id_assunto,
        titulo=valores["titulo"],
        conteudo=valores["conteudo"],
        origem=OrigemAnotacao.usuario,
    )

    db.session.add(anotacao)
    db.session.commit()

    return jsonify({
        "id": anotacao.id,
        "titulo": anotacao.titulo,
        "conteudo": anotacao.conteudo,
        "origem": anotacao.origem.value,
        "criado_em": anotacao.criado_em.isoformat() + "Z",
    }), 201


@anotacoes_bp.get("")
@jwt_required()
def listar_anotacoes(id_materia, id_assunto):
    id_usuario = int(get_jwt_identity())

    assunto = _buscar_assunto_do_usuario(id_materia, id_assunto, id_usuario)
    if not assunto:
        return jsonify({"erro": "Assunto não encontrado."}), 404

    return jsonify([
        {
            "id": a.id,
            "titulo": a.titulo,
            "origem": a.origem.value,
            "atualizado_em": a.atualizado_em.isoformat() + "Z",
        }
        for a in assunto.anotacoes
    ]), 200


@anotacoes_soltas_bp.get("/<int:id_anotacao>")
@jwt_required()
def obter_anotacao(id_anotacao):
    id_usuario = int(get_jwt_identity())

    anotacao = _buscar_anotacao_do_usuario(id_anotacao, id_usuario)
    if not anotacao:
        return jsonify({"erro": "Anotação não encontrada."}), 404

    return jsonify({
        "id": anotacao.id,
        "titulo": anotacao.titulo,
        "conteudo": anotacao.conteudo,
        "origem": anotacao.origem.value,
        "criado_em": anotacao.criado_em.isoformat() + "Z",
        "atualizado_em": anotacao.atualizado_em.isoformat() + "Z",
    }), 200


@anotacoes_soltas_bp.put("/<int:id_anotacao>")
@jwt_required()
def atualizar_anotacao(id_anotacao):
    id_usuario = int(get_jwt_identity())

    anotacao = _buscar_anotacao_do_usuario(id_anotacao, id_usuario)
    if not anotacao:
        return jsonify({"erro": "Anotação não encontrada."}), 404

    dados, erro = ler_corpo_json(request)
    if erro:
        return jsonify({"erro": erro}), 400

    # PUT parcial: só valida (e altera) o que veio no JSON.
    valores, erro = validar_campos(dados, CAMPOS_ANOTACAO, parcial=True)
    if erro:
        return jsonify({"erro": erro}), 400

    if "titulo" in valores:
        anotacao.titulo = valores["titulo"]
    if "conteudo" in valores:
        anotacao.conteudo = valores["conteudo"]

    db.session.commit()

    return jsonify({
        "id": anotacao.id,
        "titulo": anotacao.titulo,
        "conteudo": anotacao.conteudo,
        "atualizado_em": anotacao.atualizado_em.isoformat() + "Z",
    }), 200


@anotacoes_soltas_bp.delete("/<int:id_anotacao>")
@jwt_required()
def deletar_anotacao(id_anotacao):
    id_usuario = int(get_jwt_identity())

    anotacao = _buscar_anotacao_do_usuario(id_anotacao, id_usuario)
    if not anotacao:
        return jsonify({"erro": "Anotação não encontrada."}), 404

    db.session.delete(anotacao)
    db.session.commit()

    return "", 204
