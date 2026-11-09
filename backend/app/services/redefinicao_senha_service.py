"""
Recuperação de senha com código de 6 dígitos enviado por e-mail.

Regras:
- O pedido sempre recebe a mesma resposta, exista ou não a conta. Todo o trabalho
  (buscar o usuário, gerar o código, calcular o hash e enviar) roda em segundo plano,
  para que o tempo de resposta também não revele se a conta existe.
- No máximo 1 código novo por minuto por conta. O pedido repetido é ignorado em silêncio.
- O código vale por 15 minutos, é de uso único e aceita no máximo 5 tentativas.
- Toda falha na redefinição leva tempo parecido: sem conta ou sem código válido,
  é calculado um hash falso com o mesmo custo do verdadeiro.
"""

import re
import secrets
import threading
from datetime import timedelta

from flask import current_app
from werkzeug.security import check_password_hash, generate_password_hash

from ..extensions import db
from ..models import CodigoRedefinicaoSenha, Usuario
from ..utils import datas
from . import email_service
from .tokens_service import registrar_troca_de_senha

VALIDADE_CODIGO = timedelta(minutes=15)
INTERVALO_ENTRE_PEDIDOS = timedelta(minutes=1)
MAX_TENTATIVAS = 5
# [0-9] e não \d: \d também aceita dígitos de outros alfabetos (ex.: árabes).
FORMATO_CODIGO = re.compile(r"[0-9]{6}")

_hash_falso = None


def codigo_tem_formato_valido(codigo):
    return FORMATO_CODIGO.fullmatch(codigo) is not None


def gerar_codigo():
    """Código de 6 dígitos. Também usado pela troca de e-mail (troca_email_service)."""
    return f"{secrets.randbelow(10**6):06d}"  # secrets: aleatório próprio para segurança


# --- Pedido do código ---------------------------------------------------------

def agendar_pedido_de_codigo(email):
    """Dispara o pedido sem esperar por ele. Em teste roda na hora (determinístico)."""
    app = current_app._get_current_object()
    if app.config["PROCESSAR_EM_SEGUNDO_PLANO"]:
        threading.Thread(target=_executar_com_contexto, args=(app, email), daemon=True).start()
    else:
        _executar_pedido(app, email)


def _executar_com_contexto(app, email):
    # A thread nova não herda o contexto da requisição: sem isso não há db nem config.
    with app.app_context():
        _executar_pedido(app, email)


def _executar_pedido(app, email):
    try:
        solicitar_codigo(email)
    except Exception:
        # A resposta já foi enviada; o erro (ex.: SMTP fora do ar) vai só para o log.
        db.session.rollback()
        app.logger.exception("Falha ao processar pedido de redefinição de senha")


def solicitar_codigo(email):
    usuario = Usuario.query.filter_by(email=email).first()
    if usuario is None:
        return

    agora = datas.agora_utc()
    ultimo = (
        CodigoRedefinicaoSenha.query.filter_by(id_usuario=usuario.id)
        .order_by(CodigoRedefinicaoSenha.criado_em.desc())
        .first()
    )
    if ultimo is not None and agora - ultimo.criado_em < INTERVALO_ENTRE_PEDIDOS:
        return

    # O pedido novo substitui os anteriores: só o último código vale.
    CodigoRedefinicaoSenha.query.filter_by(id_usuario=usuario.id).delete()

    codigo = gerar_codigo()
    db.session.add(CodigoRedefinicaoSenha(
        id_usuario=usuario.id,
        codigo_hash=generate_password_hash(codigo),
        criado_em=agora,
        expira_em=agora + VALIDADE_CODIGO,
        tentativas=0,
    ))
    db.session.commit()

    email_service.enviar_email(
        usuario.email,
        "Seu código para redefinir a senha — Study Mind",
        f"Olá, {usuario.nome}!\n\n"
        f"Seu código para redefinir a senha é: {codigo}\n\n"
        f"Ele vale por 15 minutos e só pode ser usado uma vez.\n"
        f"Se você não pediu a troca de senha, ignore este e-mail.",
    )


# --- Redefinição ------------------------------------------------------------

def redefinir_senha(email, codigo, nova_senha):
    """Troca a senha se o código estiver certo. Devolve True/False, sem dizer o motivo."""
    usuario = Usuario.query.filter_by(email=email).first()
    registro = _codigo_utilizavel(usuario) if usuario is not None else None

    if registro is None:
        check_password_hash(_obter_hash_falso(), codigo)  # mesmo custo da conferência real
        return False

    if not check_password_hash(registro.codigo_hash, codigo):
        registro.tentativas += 1
        db.session.commit()
        return False

    registrar_troca_de_senha(usuario, nova_senha)
    registro.usado_em = datas.agora_utc()
    db.session.commit()
    return True


def _codigo_utilizavel(usuario):
    # with_for_update trava a linha no MySQL: duas tentativas simultâneas
    # não conseguem contar como uma só. O SQLite dos testes ignora.
    registro = (
        CodigoRedefinicaoSenha.query.filter_by(id_usuario=usuario.id, usado_em=None)
        .order_by(CodigoRedefinicaoSenha.criado_em.desc())
        .with_for_update()
        .first()
    )
    if registro is None:
        return None
    if datas.agora_utc() > registro.expira_em or registro.tentativas >= MAX_TENTATIVAS:
        return None
    return registro


def _obter_hash_falso():
    """Hash de um código aleatório, gerado uma vez com o mesmo método do real."""
    global _hash_falso
    if _hash_falso is None:
        _hash_falso = generate_password_hash(secrets.token_hex(8))
    return _hash_falso
