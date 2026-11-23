from io import BytesIO

from flask import Flask, Request, jsonify
from werkzeug.middleware.proxy_fix import ProxyFix

from .config import Config
from .extensions import db, jwt, cors, limiter


class RequisicaoEmMemoria(Request):
    """
    Mantém os arquivos enviados (multipart) SEMPRE na memória.

    Por padrão o Werkzeug grava em um arquivo temporário no disco todo upload
    acima de 500 KB. O PDF do aluno não pode tocar o disco, então trocamos o
    destino por um BytesIO. A memória continua limitada pelo
    MAX_CONTENT_LENGTH (config.py): acima dele a requisição nem é lida.
    """

    def _get_file_stream(self, total_content_length, content_type, filename=None, content_length=None):
        return BytesIO()


def create_app(config_class=Config):
    """Fábrica do app. Os testes passam TestConfig; o run.py usa a Config padrão."""
    app = Flask(__name__)
    # Atrás de proxy reverso (Nginx no Docker ou balanceador na hospedagem), lê
    # o IP real do aluno em X-Forwarded-For para o Flask-Limiter não agrupar
    # todos os alunos no IP interno do proxy.
    app.wsgi_app = ProxyFix(app.wsgi_app, x_for=1, x_proto=1, x_host=1)
    app.request_class = RequisicaoEmMemoria
    app.config.from_object(config_class)

    db.init_app(app)
    jwt.init_app(app)
    limiter.init_app(app)
    # Libera o Flutter Web (outra origem) a chamar a API enviando o header Authorization.
    cors.init_app(
        app,
        origins=app.config["CORS_ORIGENS"],
        allow_headers=["Content-Type", "Authorization"],
        methods=["GET", "POST", "PUT", "DELETE", "OPTIONS"],
    )

    # Importa os modelos aqui dentro (não no topo do arquivo) para garantir
    # que eles só sejam registrados depois que db.init_app já rodou.
    from . import models  # noqa: F401

    # Cada blueprint novo (flashcards, questionarios...) é registrado
    # seguindo esse mesmo padrão.
    from .routes.auth import auth_bp
    from .routes.materias import materias_bp
    from .routes.assuntos import assuntos_bp
    from .routes.flashcards import flashcards_bp, flashcards_soltos_bp
    from .routes.questionarios import questionarios_bp, questionarios_soltos_bp
    from .routes.anotacoes import anotacoes_bp, anotacoes_soltas_bp
    from .routes.dashboard import dashboard_bp
    from .routes.sessoes import sessoes_bp
    from .routes.sequencia import sequencia_bp
    from .routes.notificacoes import notificacoes_bp, dispositivos_bp
    from .routes.chat import chat_bp
    from .routes.metas import metas_bp
    from .routes.perfil import perfil_bp
    from .routes.desempenho import desempenho_bp
    from .erros import registrar_tratadores_de_erro
    from .services.tokens_service import registrar_verificacao_de_senha
    app.register_blueprint(auth_bp)
    app.register_blueprint(materias_bp)
    app.register_blueprint(assuntos_bp)
    app.register_blueprint(flashcards_bp)
    app.register_blueprint(flashcards_soltos_bp)
    app.register_blueprint(questionarios_bp)
    app.register_blueprint(questionarios_soltos_bp)
    app.register_blueprint(anotacoes_bp)
    app.register_blueprint(anotacoes_soltas_bp)
    app.register_blueprint(dashboard_bp)
    app.register_blueprint(sessoes_bp)
    app.register_blueprint(sequencia_bp)
    app.register_blueprint(notificacoes_bp)
    app.register_blueprint(dispositivos_bp)
    app.register_blueprint(chat_bp)
    app.register_blueprint(metas_bp)
    app.register_blueprint(perfil_bp)
    app.register_blueprint(desempenho_bp)

    # Erros sempre em JSON ({"erro": "..."}), inclusive os do JWT.
    registrar_tratadores_de_erro(app)
    # Recusa tokens emitidos antes da última troca de senha.
    registrar_verificacao_de_senha(jwt)

    @app.get("/saude")
    @limiter.exempt
    def saude():
        """Rota leve usada pelo healthcheck do Docker e da hospedagem."""
        return jsonify({"status": "ok"}), 200
    
    # O agendador (lembretes e cobranças) inicia por último, com tudo registrado.
    # Em teste ele nunca sobe: as threads dele rodariam jobs sobre o banco de teste
    # no meio das verificações e deixariam o resultado imprevisível.
    if not app.testing:
        from .scheduler import iniciar_agendador
        iniciar_agendador(app)
    return app