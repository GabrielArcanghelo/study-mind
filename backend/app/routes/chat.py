"""
Chat livre com a IA (Gemini), com histórico salvo no banco.

POST   /chat/conversas                       -> cria uma conversa (opcional: titulo, id_assunto)
GET    /chat/conversas                       -> lista as conversas do aluno
GET    /chat/conversas/<id>                  -> conversa com todas as mensagens
DELETE /chat/conversas/<id>                  -> apaga a conversa
POST   /chat/conversas/<id>/mensagens        -> envia uma mensagem e recebe a resposta da IA
"""

from flask import Blueprint, request, jsonify, current_app
from flask_jwt_extended import jwt_required, get_jwt_identity

from ..extensions import db
from ..models import Materia, Assunto, ConversaIA, MensagemIA
from ..services.gemini_service import ErroGeracaoIA, registrar_falha_ia
from ..services.chat_service import responder
from ..services.uso_ia_service import uso_de_hoje

chat_bp = Blueprint("chat", __name__, url_prefix="/chat/conversas")

TAMANHO_MAXIMO_MENSAGEM = 4000


def _buscar_conversa_do_usuario(id_conversa, id_usuario):
    return ConversaIA.query.filter_by(id=id_conversa, id_usuario=id_usuario).first()


def _assunto_pertence_ao_usuario(id_assunto, id_usuario):
    return (
        Assunto.query
        .join(Materia, Assunto.materias_id == Materia.id)
        .filter(Assunto.id == id_assunto, Materia.usuario_id == id_usuario)
        .first()
    ) is not None


def _serializar_mensagem(m):
    return {
        "id": m.id,
        "papel": m.papel.value,
        "conteudo": m.conteudo,
        "intencao": m.intencao.value if m.intencao else None,
        "id_questionario_gerado": m.id_questionario_gerado,
        "criado_em": m.criado_em.isoformat() + "Z",
    }


def _serializar_conversa(c):
    return {
        "id": c.id,
        "titulo": c.titulo,
        "id_assunto": c.id_assunto,
        "atualizado_em": c.atualizado_em.isoformat() + "Z",
    }


@chat_bp.post("")
@jwt_required()
def criar_conversa():
    id_usuario = int(get_jwt_identity())
    dados = request.get_json(silent=True) or {}

    titulo = dados.get("titulo")
    if titulo is not None:
        titulo = str(titulo).strip()[:150] or None

    # Se a conversa é ligada a um assunto, os questionários gerados nela
    # ficam salvos nesse assunto e podem ser respondidos e corrigidos.
    id_assunto = dados.get("id_assunto")
    if id_assunto is not None:
        if not isinstance(id_assunto, int) or not _assunto_pertence_ao_usuario(id_assunto, id_usuario):
            return jsonify({"erro": "Assunto não encontrado."}), 404

    conversa = ConversaIA(id_usuario=id_usuario, titulo=titulo, id_assunto=id_assunto)
    db.session.add(conversa)
    db.session.commit()

    return jsonify(_serializar_conversa(conversa)), 201


@chat_bp.get("")
@jwt_required()
def listar_conversas():
    id_usuario = int(get_jwt_identity())

    conversas = (
        ConversaIA.query
        .filter_by(id_usuario=id_usuario)
        .order_by(ConversaIA.atualizado_em.desc())
        .all()
    )
    return jsonify([_serializar_conversa(c) for c in conversas]), 200


@chat_bp.get("/<int:id_conversa>")
@jwt_required()
def obter_conversa(id_conversa):
    id_usuario = int(get_jwt_identity())

    conversa = _buscar_conversa_do_usuario(id_conversa, id_usuario)
    if not conversa:
        return jsonify({"erro": "Conversa não encontrada."}), 404

    resposta = _serializar_conversa(conversa)
    resposta["mensagens"] = [_serializar_mensagem(m) for m in conversa.mensagens]
    return jsonify(resposta), 200


@chat_bp.delete("/<int:id_conversa>")
@jwt_required()
def excluir_conversa(id_conversa):
    id_usuario = int(get_jwt_identity())

    conversa = _buscar_conversa_do_usuario(id_conversa, id_usuario)
    if not conversa:
        return jsonify({"erro": "Conversa não encontrada."}), 404

    db.session.delete(conversa)
    db.session.commit()
    return "", 204


@chat_bp.post("/<int:id_conversa>/mensagens")
@jwt_required()
def enviar_mensagem(id_conversa):
    id_usuario = int(get_jwt_identity())

    conversa = _buscar_conversa_do_usuario(id_conversa, id_usuario)
    if not conversa:
        return jsonify({"erro": "Conversa não encontrada."}), 404

    dados = request.get_json(silent=True) or {}
    texto = (dados.get("conteudo") or "").strip()

    if not texto:
        return jsonify({"erro": "O campo conteudo é obrigatório."}), 400
    if len(texto) > TAMANHO_MAXIMO_MENSAGEM:
        return jsonify({"erro": f"A mensagem pode ter no máximo {TAMANHO_MAXIMO_MENSAGEM} caracteres."}), 400

    # Limite diário: protege a cota da IA e evita abuso.
    limite = current_app.config["LIMITE_DIARIO_IA"]
    usadas = uso_de_hoje(id_usuario)
    if usadas >= limite:
        return jsonify({"erro": f"Você atingiu o limite de {limite} mensagens por dia. Volte amanhã!"}), 429

    try:
        resposta, id_questionario, flashcards_criados = responder(conversa, texto, id_usuario)
        db.session.commit()
    except ErroGeracaoIA as exc:
        db.session.rollback()  # desfaz tudo (inclusive questionário criado no meio do caminho)
        return jsonify({"erro": registrar_falha_ia(f"chat, conversa {id_conversa}", exc)}), 502

    return jsonify({
        "mensagem": _serializar_mensagem(resposta),
        "id_questionario": id_questionario,
        "flashcards_criados": flashcards_criados,
        "uso": {"mensagens_hoje": usadas + 1, "limite_diario": limite},
    }), 201