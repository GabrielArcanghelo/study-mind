"""
Rotas de autenticação.

POST /auth/registrar        -> cria um novo usuário
POST /auth/login            -> confere email/senha e devolve o token de acesso e o de atualização
POST /auth/refresh          -> recebe o token de atualização e devolve um novo token de acesso
POST /auth/esqueci-senha    -> pede um código de 6 dígitos por e-mail (resposta sempre igual)
POST /auth/redefinir-senha  -> troca a senha com o código e derruba as sessões antigas

As funções de validação e serialização do usuário também são usadas por routes/perfil.py.
"""

import re

from flask import Blueprint, request, jsonify
from werkzeug.security import generate_password_hash, check_password_hash
from flask_jwt_extended import (
    create_access_token,
    create_refresh_token,
    current_user,
    jwt_required,
)

from .. import config
from ..extensions import db, limiter
from ..models import Usuario
from ..services import redefinicao_senha_service as redefinicao
from ..services.tokens_service import claims_do_usuario
from ..utils.validacao import Campo, LIMITE_NOME_USUARIO, validar_campos

auth_bp = Blueprint("auth", __name__, url_prefix="/auth")

# Mesmas regras do formulário de cadastro do app (frontend/lib/core/utils/validadores.dart),
# para que o back-end não aceite o que o app recusaria.
FORMATO_EMAIL = re.compile(r"^[^\s@]+@[^\s@]+\.[^\s@]+$")
TAMANHO_MINIMO_SENHA = 6

MENSAGEM_PEDIDO_RECEBIDO = (
    "Se houver uma conta com esse e-mail, enviaremos um código de 6 dígitos. "
    "Ele vale por 15 minutos."
)


def normalizar_email(email):
    """Remove espaços das pontas e põe em minúsculas.

    Assim "Maria@Exemplo.com" e "maria@exemplo.com" são a mesma conta, tanto no
    cadastro quanto no login, sem depender da collation do MySQL.
    """
    return email.strip().lower()


def validar_nova_senha(senha):
    """Regra única de senha (cadastro, redefinição e Perfil). Devolve a mensagem de erro ou None."""
    if len(senha) < TAMANHO_MINIMO_SENHA:
        return f"A senha deve ter pelo menos {TAMANHO_MINIMO_SENHA} caracteres."
    return None


def validar_nome(dados):
    """Regra única do nome (cadastro e Perfil): texto, sem espaços nas pontas, não vazio,
    até o tamanho da coluna. Devolve (nome pronto para salvar, None) ou (None, mensagem)."""
    valores, erro = validar_campos(dados, [Campo("nome", limite=LIMITE_NOME_USUARIO)])
    if erro:
        return None, erro
    return valores["nome"], None


def usuario_para_json(usuario):
    return {"id": usuario.id, "nome": usuario.nome, "email": usuario.email}


def emitir_tokens(usuario):
    """Par de tokens com a claim da última troca de senha (login e troca no Perfil)."""
    # identity é o que fica "dentro" do token — aqui, o id do usuário.
    # Views protegidas depois vão usar get_jwt_identity() para recuperar isso.
    # A claim com a data da última troca de senha permite derrubar sessões antigas.
    claims = claims_do_usuario(usuario)
    return {
        "token_acesso": create_access_token(identity=str(usuario.id), additional_claims=claims),
        # O token de atualização dura bem mais e só é aceito em /auth/refresh.
        "token_atualizacao": create_refresh_token(identity=str(usuario.id), additional_claims=claims),
    }


@auth_bp.post("/registrar")
@limiter.limit(config.LIMITE_REGISTRAR)
def registrar():
    dados = request.get_json(silent=True) or {}

    nome = dados.get("nome")
    email = dados.get("email")
    senha = dados.get("senha")

    # Validação básica — sem isso, um JSON incompleto quebraria o resto da função
    if not nome or not email or not senha:
        return jsonify({"erro": "Os campos nome, email e senha são obrigatórios."}), 400

    # Um número ou lista no JSON passaria pelo teste acima e quebraria o .strip() abaixo.
    if not all(isinstance(campo, str) for campo in (nome, email, senha)):
        return jsonify({"erro": "Os campos nome, email e senha devem ser texto."}), 400

    nome, erro_nome = validar_nome(dados)  # só espaços ou acima de 120 caracteres
    if erro_nome:
        return jsonify({"erro": erro_nome}), 400
    email = normalizar_email(email)

    if not FORMATO_EMAIL.match(email):
        return jsonify({"erro": "Informe um e-mail válido."}), 400

    erro_senha = validar_nova_senha(senha)
    if erro_senha:
        return jsonify({"erro": erro_senha}), 400

    # Garante que não existe outro usuário com o mesmo email.
    # A tabela já tem UNIQUE(email), mas checar aqui antes permite devolver
    # uma mensagem clara em vez de um erro bruto de banco de dados.
    if Usuario.query.filter_by(email=email).first():
        return jsonify({"erro": "Já existe um usuário cadastrado com esse email."}), 409

    novo_usuario = Usuario(
        nome=nome,
        email=email,
        senha_hash=generate_password_hash(senha),  # nunca salvar a senha em texto puro
    )

    db.session.add(novo_usuario)
    db.session.commit()  # é só aqui que o INSERT realmente acontece no MySQL

    return jsonify({
        "mensagem": "Usuário cadastrado com sucesso.",
        "usuario": usuario_para_json(novo_usuario),
    }), 201


@auth_bp.post("/login")
@limiter.limit(config.LIMITE_LOGIN)
def login():
    dados = request.get_json(silent=True) or {}

    email = dados.get("email")
    senha = dados.get("senha")

    if not email or not senha:
        return jsonify({"erro": "Os campos email e senha são obrigatórios."}), 400

    # Sem essa checagem, um número no JSON quebraria o .lower() com erro 500.
    if not isinstance(email, str) or not isinstance(senha, str):
        return jsonify({"erro": "Os campos email e senha devem ser texto."}), 400

    email = normalizar_email(email)

    usuario = Usuario.query.filter_by(email=email).first()

    # Mesma mensagem de erro tanto para "email não existe" quanto para "senha errada" —
    # de propósito, para não dar pista a quem está tentando adivinhar emails cadastrados.
    if not usuario or not check_password_hash(usuario.senha_hash, senha):
        return jsonify({"erro": "Email ou senha inválidos."}), 401

    return jsonify({**emitir_tokens(usuario), "usuario": usuario_para_json(usuario)}), 200


@auth_bp.post("/refresh")
@jwt_required(refresh=True)  # só aceita o token de atualização; o de acesso dá 401
def refresh():
    # Conta excluída nem chega aqui: o user_lookup (tokens_service.py) já responde 401.
    usuario = current_user
    token_acesso = create_access_token(identity=str(usuario.id), additional_claims=claims_do_usuario(usuario))
    return jsonify({"token_acesso": token_acesso}), 200


@auth_bp.post("/esqueci-senha")
@limiter.limit(config.LIMITE_ESQUECI_SENHA)
def esqueci_senha():
    dados = request.get_json(silent=True) or {}
    email = dados.get("email")

    # Só erros de formato saem daqui: eles não dependem de a conta existir.
    if not email:
        return jsonify({"erro": "O campo email é obrigatório."}), 400
    if not isinstance(email, str):
        return jsonify({"erro": "O campo email deve ser texto."}), 400

    email = normalizar_email(email)
    if not FORMATO_EMAIL.match(email):
        return jsonify({"erro": "Informe um e-mail válido."}), 400

    # Responde na hora; buscar a conta, gerar o código e enviar acontece em segundo plano.
    redefinicao.agendar_pedido_de_codigo(email)
    return jsonify({"mensagem": MENSAGEM_PEDIDO_RECEBIDO}), 200


@auth_bp.post("/redefinir-senha")
@limiter.limit(config.LIMITE_REDEFINIR_SENHA)
def redefinir_senha():
    dados = request.get_json(silent=True) or {}
    email = dados.get("email")
    codigo = dados.get("codigo")
    nova_senha = dados.get("nova_senha")

    if not email or not codigo or not nova_senha:
        return jsonify({"erro": "Os campos email, codigo e nova_senha são obrigatórios."}), 400
    if not all(isinstance(campo, str) for campo in (email, codigo, nova_senha)):
        return jsonify({"erro": "Os campos email, codigo e nova_senha devem ser texto."}), 400

    # Erros de formato vêm antes da conferência e não gastam tentativa.
    erro_senha = validar_nova_senha(nova_senha)
    if erro_senha:
        return jsonify({"erro": erro_senha}), 400
    codigo = codigo.strip()
    if not redefinicao.codigo_tem_formato_valido(codigo):
        return jsonify({"erro": "O código deve ter 6 dígitos."}), 400

    # Uma mensagem só para todos os casos: não diz se a conta existe nem por que falhou.
    if not redefinicao.redefinir_senha(normalizar_email(email), codigo, nova_senha):
        return jsonify({"erro": "Código inválido ou expirado."}), 400

    return jsonify({"mensagem": "Senha redefinida com sucesso. Entre com a nova senha."}), 200