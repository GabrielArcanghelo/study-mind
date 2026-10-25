"""
Derruba as sessões antigas quando a senha muda.

Todo token (de acesso e de atualização) leva a claim "senha_alterada_em" com a data
da última troca de senha (ou None). Se ela não bater com a do banco, o token é
de antes da troca e é recusado com 401.
Não usamos o "iat": ele tem precisão de segundos e vem do relógio da biblioteca,
não do agora_utc(), então nem dá para simular nos testes.

Também carrega o usuário dono do token (current_user nas rotas). Se a conta foi
excluída, qualquer token dela vira 401 em todas as rotas.
"""

from datetime import timedelta, timezone

from flask import g
from werkzeug.security import generate_password_hash

from ..extensions import db
from ..models import Usuario
from ..utils import datas

CLAIM_SENHA = "senha_alterada_em"


def carimbo_da_senha(usuario):
    if usuario.senha_alterada_em is None:
        return None
    return int(usuario.senha_alterada_em.replace(tzinfo=timezone.utc).timestamp())


def claims_do_usuario(usuario):
    return {CLAIM_SENHA: carimbo_da_senha(usuario)}


def registrar_troca_de_senha(usuario, nova_senha):
    """Grava a senha nova e invalida todos os tokens emitidos antes (não faz commit).

    Usada pela redefinição com código e pela troca de senha no Perfil.
    """
    usuario.senha_hash = generate_password_hash(nova_senha)
    # Sem frações: o MySQL arredondaria e o valor do banco não bateria com o do token.
    carimbo = datas.agora_utc().replace(microsecond=0)
    anterior = usuario.senha_alterada_em
    # Duas trocas no mesmo segundo teriam o mesmo carimbo e os tokens da primeira
    # continuariam valendo. O carimbo precisa sempre aumentar.
    if anterior is not None and carimbo <= anterior:
        carimbo = anterior + timedelta(seconds=1)
    usuario.senha_alterada_em = carimbo


# Em toda rota protegida o flask-jwt-extended chama primeiro o blocklist e depois o
# user_lookup, e os dois precisam do mesmo usuário. O blocklist sempre consulta o
# banco e guarda o resultado em flask.g; o user_lookup só reaproveita.
# A chave (sub, jti) garante que o user_lookup nunca pega o usuário de outro token.

def _chave_do_token(dados):
    return (dados["sub"], dados["jti"])


def registrar_verificacao_de_senha(jwt):
    @jwt.token_in_blocklist_loader
    def emitido_antes_da_troca_de_senha(cabecalho, dados):
        usuario = db.session.get(Usuario, int(dados["sub"]))
        g.usuario_do_token = (_chave_do_token(dados), usuario)
        if usuario is None:
            return False  # conta excluída: quem responde é o user_lookup (abaixo)
        # Tokens sem a claim (antigos) valem enquanto a senha nunca foi trocada.
        return dados.get(CLAIM_SENHA) != carimbo_da_senha(usuario)

    # Devolver None aqui faz o flask-jwt-extended chamar o
    # user_lookup_error_loader (erros.py), que responde 401.
    @jwt.user_lookup_loader
    def usuario_do_token(cabecalho, dados):
        guardado = g.get("usuario_do_token")
        if guardado is not None and guardado[0] == _chave_do_token(dados):
            return guardado[1]
        return db.session.get(Usuario, int(dados["sub"]))
