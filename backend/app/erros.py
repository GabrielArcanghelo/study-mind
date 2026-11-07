"""
Tratamento global de erros: toda falha da API volta em JSON no mesmo formato,
{"erro": "mensagem"}, o mesmo que as rotas já usam. Sem isso o Flask devolveria
páginas HTML para 404/405/500 e o flask-jwt-extended devolveria {"msg": ...},
o que obrigaria o app Flutter a tratar vários formatos diferentes.
"""

from flask import jsonify
from werkzeug.exceptions import HTTPException

from .extensions import db, jwt
from .services.uso_ia_service import LimiteIAAtingido

MENSAGENS_HTTP = {
    400: "Requisição inválida.",
    404: "Recurso não encontrado.",
    405: "Método não permitido para esta rota.",
    413: "O arquivo deve ter no máximo 10 MB.",
    415: "Envie o corpo da requisição como JSON.",
    429: "Muitas requisições. Tente novamente em instantes.",
}


def registrar_tratadores_de_erro(app):

    # --- Erros HTTP "normais" (404, 405, 400...) -----------------------------
    @app.errorhandler(HTTPException)
    def tratar_http(exc):
        # Resposta pronta anexada ao erro: o 503 dos limites por minuto da IA
        # (utils/limite_ia.py), que já sai em {"erro": ...}.
        if exc.response is not None:
            return exc.response
        mensagem = MENSAGENS_HTTP.get(exc.code, exc.description)
        return jsonify({"erro": mensagem}), exc.code

    # --- Cota de uso da IA (services/uso_ia_service.py) -----------------------
    # 429 = limite diário do aluno; 503 = teto diário do servidor inteiro.
    @app.errorhandler(LimiteIAAtingido)
    def tratar_limite_ia(exc):
        return jsonify({"erro": exc.mensagem}), exc.status

    # --- Qualquer outra exceção não prevista (bug, banco fora do ar...) ------
    @app.errorhandler(Exception)
    def tratar_inesperado(exc):
        db.session.rollback()  # não deixa a sessão do banco "suja" para a próxima requisição
        app.logger.exception("Erro inesperado: %s", exc)  # o detalhe vai para o terminal, não para o aluno
        return jsonify({"erro": "Erro interno do servidor. Tente novamente em instantes."}), 500

    # --- Erros de autenticação JWT (padronizados para 401 + {"erro": ...}) ---
    @jwt.unauthorized_loader
    def token_ausente(motivo):
        return jsonify({"erro": "Token de acesso ausente. Faça login."}), 401

    @jwt.invalid_token_loader
    def token_invalido(motivo):
        return jsonify({"erro": "Token inválido. Faça login novamente."}), 401

    @jwt.expired_token_loader
    def token_expirado(cabecalho, dados):
        return jsonify({"erro": "Sessão expirada. Faça login novamente."}), 401

    # Token emitido antes da última troca de senha (services/tokens_service.py).
    @jwt.revoked_token_loader
    def token_revogado(cabecalho, dados):
        return jsonify({"erro": "Sua senha foi alterada. Faça login novamente."}), 401

    # Token de uma conta que não existe mais (excluída pelo Perfil).
    @jwt.user_lookup_error_loader
    def usuario_inexistente(cabecalho, dados):
        return jsonify({"erro": "Usuário não encontrado. Faça login novamente."}), 401