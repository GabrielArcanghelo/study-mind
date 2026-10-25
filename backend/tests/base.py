"""
Base comum dos testes: app Flask de teste + banco SQLite em memória.

Os testes usam a fábrica real, create_app(TestConfig): mesmos blueprints,
tratadores de erro e extensões da aplicação. A TestConfig tem valores fixos
(SQLite em memória, sem chave do Gemini) que o .env não consegue sobrescrever,
e com TESTING=True o agendador não é iniciado.
"""

import unittest
from contextlib import contextmanager
from datetime import datetime, timedelta
from unittest.mock import patch

from app import create_app
from app.config import TestConfig
from app.extensions import db

SENHA_PADRAO = "segredo123"


@contextmanager
def relogio_brasilia(ano, mes, dia, hora, minuto):
    """Simula o relógio: recebe o horário de Brasília e entrega o UTC correspondente (+3h)."""
    utc = datetime(ano, mes, dia, hora, minuto) + timedelta(hours=3)
    with patch("app.utils.datas.agora_utc", return_value=utc):
        yield


def termina_em_z(valor):
    """Data ISO 8601 em UTC com sufixo Z (convenção da API)."""
    if not isinstance(valor, str) or not valor.endswith("Z"):
        return False
    try:
        datetime.fromisoformat(valor[:-1])
    except ValueError:
        return False
    return True


class TesteComBanco(unittest.TestCase):
    """Cada teste começa com um banco vazio e um cliente HTTP novo."""

    def setUp(self):
        self.app = create_app(TestConfig)
        self.contexto = self.app.app_context()
        self.contexto.push()
        db.create_all()
        self.cliente = self.app.test_client()

    def tearDown(self):
        db.session.remove()
        db.drop_all()
        db.engine.dispose()  # fecha a conexão SQLite deste app (cada teste cria um app novo)
        self.contexto.pop()

    # --- Atalhos usados por vários testes ------------------------------------

    def registrar(self, email, senha=SENHA_PADRAO, nome="Maria"):
        return self.cliente.post(
            "/auth/registrar", json={"nome": nome, "email": email, "senha": senha}
        )

    def entrar(self, email, senha=SENHA_PADRAO):
        return self.cliente.post("/auth/login", json={"email": email, "senha": senha})

    def criar_usuario_logado(self, email="ana@teste.com"):
        """Cadastra e faz login. Devolve (id do usuário, headers com o token)."""
        self.registrar(email)
        corpo = self.entrar(email).get_json()
        headers = {"Authorization": "Bearer " + corpo["token_acesso"]}
        return corpo["usuario"]["id"], headers

    def criar_materia_e_assunto(self, headers):
        """Cria "Matemática" → "Frações". Devolve (id da matéria, id do assunto)."""
        id_materia = self.cliente.post(
            "/materias", json={"nome": "Matemática"}, headers=headers
        ).get_json()["id"]
        id_assunto = self.cliente.post(
            f"/materias/{id_materia}/assuntos", json={"nome": "Frações"}, headers=headers
        ).get_json()["id"]
        return id_materia, id_assunto
