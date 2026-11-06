"""
Perfil do aluno logado (US04).

GET    /perfil        -> dados da conta
PUT    /perfil        -> altera o nome (o e-mail não muda por aqui)
PUT    /perfil/senha  -> troca a senha, derruba as outras sessões e devolve tokens novos
DELETE /perfil        -> exclui a conta e todos os dados do aluno (LGPD)

Senha conferida errada devolve 403, nunca 401: no app, todo 401 é tratado como
token vencido (refresh + nova tentativa) e terminaria deslogando o aluno.
"""

from flask import Blueprint, jsonify, request
from flask_jwt_extended import current_user, jwt_required
from werkzeug.security import check_password_hash

from .. import config
from ..extensions import db, limiter
from ..services.tokens_service import registrar_troca_de_senha
from ..utils.validacao import ler_corpo_json
from .auth import emitir_tokens, usuario_para_json, validar_nome, validar_nova_senha

perfil_bp = Blueprint("perfil", __name__, url_prefix="/perfil")


@perfil_bp.get("")
@jwt_required()
def obter_perfil():
    return jsonify(usuario_para_json(current_user)), 200


@perfil_bp.put("")
@jwt_required()
def alterar_nome():
    dados, erro = ler_corpo_json(request)
    if erro:
        return jsonify({"erro": erro}), 400

    nome, erro = validar_nome(dados)
    if erro:
        return jsonify({"erro": erro}), 400

    current_user.nome = nome
    db.session.commit()
    return jsonify(usuario_para_json(current_user)), 200


@perfil_bp.put("/senha")
@limiter.limit(config.LIMITE_ALTERAR_SENHA)
@jwt_required()
def alterar_senha():
    dados, erro = ler_corpo_json(request)
    if erro:
        return jsonify({"erro": erro}), 400

    senha_atual = dados.get("senha_atual")
    nova_senha = dados.get("nova_senha")
    if not senha_atual or not nova_senha:
        return jsonify({"erro": "Os campos senha_atual e nova_senha são obrigatórios."}), 400
    if not isinstance(senha_atual, str) or not isinstance(nova_senha, str):
        return jsonify({"erro": "Os campos senha_atual e nova_senha devem ser texto."}), 400

    # Erro de formato antes da conferência: não gasta o cálculo do hash.
    erro_senha = validar_nova_senha(nova_senha)
    if erro_senha:
        return jsonify({"erro": erro_senha}), 400

    usuario = current_user
    if not check_password_hash(usuario.senha_hash, senha_atual):
        return jsonify({"erro": "Senha atual incorreta."}), 403

    registrar_troca_de_senha(usuario, nova_senha)
    db.session.commit()

    # Os tokens antigos (deste e dos outros aparelhos) deixam de valer a partir de agora.
    # Este aparelho continua logado com o par novo, que já leva o carimbo da troca.
    return jsonify({
        "mensagem": "Senha alterada com sucesso.",
        **emitir_tokens(usuario),
        "usuario": usuario_para_json(usuario),
    }), 200


@perfil_bp.delete("")
@limiter.limit(config.LIMITE_EXCLUIR_CONTA)
@jwt_required()
def excluir_conta():
    dados, erro = ler_corpo_json(request)
    if erro:
        return jsonify({"erro": erro}), 400

    senha = dados.get("senha")
    if not senha:
        return jsonify({"erro": "O campo senha é obrigatório."}), 400
    if not isinstance(senha, str):
        return jsonify({"erro": "O campo senha deve ser texto."}), 400

    if not check_password_hash(current_user.senha_hash, senha):
        return jsonify({"erro": "Senha incorreta."}), 403

    # As relationships com cascade (models.py) apagam todos os dados do aluno,
    # tabela por tabela, sem depender do ON DELETE CASCADE do MySQL.
    db.session.delete(current_user)
    db.session.commit()
    return jsonify({"mensagem": "Conta excluída com sucesso."}), 200
