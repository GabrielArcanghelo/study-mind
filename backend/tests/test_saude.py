"""Testes da rota de saúde (/saude) e do ProxyFix para execução em Docker/produção."""

import unittest

from flask import request
from werkzeug.middleware.proxy_fix import ProxyFix

from app import create_app
from app.config import TestConfig


class SaudeEProxyTest(unittest.TestCase):
    def setUp(self):
        self.app = create_app(TestConfig)
        self.cliente = self.app.test_client()

    def test_rota_saude_responde_200_ok(self):
        resposta = self.cliente.get("/saude")
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(resposta.get_json(), {"status": "ok"})

    def test_proxy_fix_usa_x_forwarded_for_como_remote_addr(self):
        self.assertIsInstance(self.app.wsgi_app, ProxyFix)
        ip_visto = []

        @self.app.before_request
        def _capturar_ip():
            ip_visto.append(request.remote_addr)

        self.cliente.get(
            "/saude",
            headers={"X-Forwarded-For": "203.0.113.42"},
            environ_base={"REMOTE_ADDR": "172.18.0.2"},
        )
        self.assertEqual(ip_visto, ["203.0.113.42"])


if __name__ == "__main__":
    unittest.main()
