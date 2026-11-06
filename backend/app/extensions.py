"""
Instância única do SQLAlchemy, criada sem estar ligada a nenhuma aplicação
ainda. Ela é "conectada" de fato dentro de create_app() (padrão application
factory). Fica num arquivo separado para que models.py e routes/ possam
importar `db` sem gerar importação circular com app/__init__.py.
"""

from flask_sqlalchemy import SQLAlchemy
from flask_jwt_extended import JWTManager
from flask_cors import CORS
from flask_limiter import Limiter
from flask_limiter.util import get_remote_address

db = SQLAlchemy()
jwt = JWTManager()
cors = CORS()
# Limite de requisições por IP nas rotas sensíveis (login, cadastro, senha,
# exclusão de conta). Sem limite padrão: só valem os @limiter.limit das rotas.
limiter = Limiter(key_func=get_remote_address)
