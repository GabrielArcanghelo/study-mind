"""
Limites por minuto das rotas de IA (flask-limiter), além da cota diária do aluno.

- Por aluno (chave = id do JWT, não o IP): um aluno que dispara várias gerações
  seguidas não ocupa a cota por minuto do Google que é de todos. Vários alunos
  na mesma rede (laboratório, Wi-Fi da faculdade) não se atrapalham.
- Global (uma chave só para o servidor): a soma de todos os alunos fica abaixo
  da cota por minuto do Google. Sem isso o Google recusaria e o aluno veria
  "IA indisponível"; com isso ele vê "tente em instantes".

Os dois são "shared_limit": as quatro rotas de IA dividem o mesmo contador.

Por que 503, e não 429? No app, o 429 quer dizer "limite DIÁRIO atingido": o chat
bloqueia o envio até o fim do dia. Uma rajada passa em segundos, então usa o 503
("indisponível agora, tente de novo"), que o app trata como falha passageira.

Uso (sempre ABAIXO do @jwt_required, para o id do aluno já estar disponível):

    @bp.post("/gerar")
    @jwt_required()
    @limite_ia
    def gerar(...): ...
"""

from flask import current_app, jsonify, make_response
from flask_jwt_extended import get_jwt_identity

from ..extensions import limiter

MENSAGEM_RAJADA_ALUNO = "Você está usando a IA rápido demais. Aguarde um minuto e tente novamente."
MENSAGEM_RAJADA_GLOBAL = "Muitos alunos estão usando a IA agora. Tente novamente em instantes."


def _limite_aluno():
    return current_app.config["LIMITE_IA_POR_MINUTO_ALUNO"]


def _limite_global():
    return current_app.config["LIMITE_IA_POR_MINUTO_GLOBAL"]


def _chave_aluno():
    return f"aluno:{get_jwt_identity()}"


def _resposta_503(mensagem):
    # O flask-limiter devolve esta resposta no lugar do 429 padrão (erros.py).
    return lambda _limite: make_response(jsonify({"erro": mensagem}), 503)


def limite_ia(view):
    view = limiter.shared_limit(
        _limite_aluno, scope="ia_aluno", key_func=_chave_aluno,
        on_breach=_resposta_503(MENSAGEM_RAJADA_ALUNO),
    )(view)
    view = limiter.shared_limit(
        _limite_global, scope="ia_global", key_func=lambda: "servidor",
        on_breach=_resposta_503(MENSAGEM_RAJADA_GLOBAL),
    )(view)
    return view
