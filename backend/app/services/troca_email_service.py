"""
Troca de e-mail no Perfil com código de 6 dígitos enviado ao e-mail NOVO.

Mesmas regras da recuperação de senha (redefinicao_senha_service):
- No máximo 1 código novo por minuto por conta.
- O código vale por 15 minutos, é de uso único e aceita no máximo 5 tentativas.
- Só o hash do código é guardado; o pedido novo substitui os anteriores.

Diferenças, porque aqui o aluno já está logado e confirmou a senha atual:
- Os erros podem ser específicos (e-mail em uso, aguarde 1 minuto): não há conta
  anônima a proteger contra enumeração.
- Só o ENVIO do e-mail roda em segundo plano, para a resposta não esperar o SMTP.

Após a troca, as sessões continuam valendo: o token identifica o aluno pelo id,
e a senha não mudou. O e-mail antigo recebe um aviso, para o dono perceber uma
troca que não fez.
"""

from werkzeug.security import check_password_hash, generate_password_hash

from ..extensions import db
from ..models import CodigoRedefinicaoSenha, CodigoTrocaEmail, Usuario
from ..utils import datas
from . import email_service
from .redefinicao_senha_service import (
    INTERVALO_ENTRE_PEDIDOS,
    MAX_TENTATIVAS,
    VALIDADE_CODIGO,
    gerar_codigo,
)

TAMANHO_MAXIMO_EMAIL = 150  # coluna usuario.email

# Resultados da confirmação (a rota escolhe o status HTTP).
CONFIRMADO = "confirmado"
CODIGO_INVALIDO = "codigo_invalido"
EMAIL_EM_USO = "email_em_uso"


def email_em_uso(email, id_usuario):
    """True se outra conta já usa este e-mail (RN02)."""
    return Usuario.query.filter(Usuario.email == email, Usuario.id != id_usuario).first() is not None


def pediu_ha_menos_de_um_minuto(id_usuario):
    ultimo = (
        CodigoTrocaEmail.query.filter_by(id_usuario=id_usuario)
        .order_by(CodigoTrocaEmail.criado_em.desc())
        .first()
    )
    return ultimo is not None and datas.agora_utc() - ultimo.criado_em < INTERVALO_ENTRE_PEDIDOS


def solicitar_codigo(usuario, email_novo):
    """Gera o código, grava o hash e envia ao e-mail novo. Quem chama já validou tudo."""
    agora = datas.agora_utc()
    # O pedido novo substitui os anteriores: só o último código vale.
    CodigoTrocaEmail.query.filter_by(id_usuario=usuario.id).delete()

    codigo = gerar_codigo()
    db.session.add(CodigoTrocaEmail(
        id_usuario=usuario.id,
        email_novo=email_novo,
        codigo_hash=generate_password_hash(codigo),
        criado_em=agora,
        expira_em=agora + VALIDADE_CODIGO,
        tentativas=0,
    ))
    db.session.commit()

    email_service.enviar_em_segundo_plano(
        email_novo,
        "Confirme seu novo e-mail — Study Mind",
        f"Olá, {usuario.nome}!\n\n"
        f"Seu código para confirmar o novo e-mail é: {codigo}\n\n"
        f"Ele vale por 15 minutos e só pode ser usado uma vez.\n"
        f"Se você não pediu esta troca, ignore este e-mail.",
    )


def confirmar_troca(usuario, codigo):
    """Troca o e-mail se o código estiver certo. Devolve CONFIRMADO, CODIGO_INVALIDO ou EMAIL_EM_USO."""
    registro = _codigo_utilizavel(usuario)
    if registro is None:
        return CODIGO_INVALIDO

    if not check_password_hash(registro.codigo_hash, codigo):
        registro.tentativas += 1
        db.session.commit()
        return CODIGO_INVALIDO

    # Outra conta pode ter se cadastrado com esse e-mail depois do pedido.
    if email_em_uso(registro.email_novo, usuario.id):
        db.session.rollback()  # solta a trava da linha do código
        return EMAIL_EM_USO

    email_antigo = usuario.email
    usuario.email = registro.email_novo
    registro.usado_em = datas.agora_utc()
    # Um código de "esqueci a senha" pedido antes da troca não deve continuar valendo.
    CodigoRedefinicaoSenha.query.filter_by(id_usuario=usuario.id).delete()
    db.session.commit()

    email_service.enviar_em_segundo_plano(
        email_antigo,
        "Seu e-mail foi alterado — Study Mind",
        f"Olá, {usuario.nome}!\n\n"
        f"O e-mail da sua conta no Study Mind foi alterado para {usuario.email}.\n"
        f"Se não foi você, redefina sua senha e entre em contato com o suporte.",
    )
    return CONFIRMADO


def _codigo_utilizavel(usuario):
    # with_for_update trava a linha no MySQL: duas tentativas simultâneas
    # não conseguem contar como uma só. O SQLite dos testes ignora.
    registro = (
        CodigoTrocaEmail.query.filter_by(id_usuario=usuario.id, usado_em=None)
        .order_by(CodigoTrocaEmail.criado_em.desc())
        .with_for_update()
        .first()
    )
    if registro is None:
        return None
    if datas.agora_utc() > registro.expira_em or registro.tentativas >= MAX_TENTATIVAS:
        return None
    return registro
