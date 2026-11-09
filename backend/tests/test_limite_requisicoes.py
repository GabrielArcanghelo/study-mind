"""
Testes do limite de requisições por IP (flask-limiter) nas rotas sensíveis.

A TestConfig desliga o limite, porque os outros testes fazem muitos logins
seguidos. Aqui ele é ligado por uma configuração própria.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_limite_requisicoes -v
"""

from app import create_app
from app.config import TestConfig
from app.extensions import db, limiter

from tests.base import TesteComBanco

MENSAGEM_429 = "Muitas requisições. Tente novamente em instantes."


class ConfigComLimite(TestConfig):
    RATELIMIT_ENABLED = True


class TesteLimiteRequisicoes(TesteComBanco):
    def setUp(self):
        self.app = create_app(ConfigComLimite)
        self.contexto = self.app.app_context()
        self.contexto.push()
        db.create_all()
        self.cliente = self.app.test_client()
        # A contagem fica na memória do processo: zera para um teste não herdar
        # as tentativas do anterior.
        limiter.reset()

    def tearDown(self):
        limiter.reset()
        super().tearDown()

    def assert_bloqueado(self, resposta):
        self.assertEqual(resposta.status_code, 429)
        self.assertEqual(resposta.get_json(), {"erro": MENSAGEM_429})

    def login_errado(self, ip="10.0.0.1"):
        return self.cliente.post(
            "/auth/login",
            json={"email": "ninguem@teste.com", "senha": "Errada123"},
            environ_base={"REMOTE_ADDR": ip},
        )

    def test_login_bloqueia_a_partir_da_11a_tentativa_no_minuto(self):
        for _ in range(10):
            self.assertEqual(self.login_errado().status_code, 401)
        self.assert_bloqueado(self.login_errado())

    def test_o_limite_e_por_ip(self):
        for _ in range(10):
            self.login_errado(ip="10.0.0.1")
        self.assert_bloqueado(self.login_errado(ip="10.0.0.1"))
        # Outro IP continua entrando normalmente.
        self.assertEqual(self.login_errado(ip="10.0.0.2").status_code, 401)

    def test_esqueci_senha_bloqueia_a_partir_da_6a_tentativa(self):
        for i in range(5):
            resposta = self.cliente.post(
                "/auth/esqueci-senha", json={"email": f"aluno{i}@teste.com"}
            )
            self.assertNotEqual(resposta.status_code, 429)
        resposta = self.cliente.post(
            "/auth/esqueci-senha", json={"email": "aluno9@teste.com"}
        )
        self.assert_bloqueado(resposta)

    def test_alterar_senha_bloqueia_a_partir_da_6a_tentativa(self):
        _, headers = self.criar_usuario_logado("ana@teste.com")
        corpo = {"senha_atual": "Errada123", "nova_senha": "NovaSenha123"}
        for _ in range(5):
            resposta = self.cliente.put("/perfil/senha", json=corpo, headers=headers)
            self.assertEqual(resposta.status_code, 403)
        self.assert_bloqueado(
            self.cliente.put("/perfil/senha", json=corpo, headers=headers)
        )

    def test_pedir_codigo_email_bloqueia_a_partir_da_6a_tentativa(self):
        _, headers = self.criar_usuario_logado("ana@teste.com")
        corpo = {"novo_email": "ana.nova@teste.com", "senha_atual": "Errada123"}
        for _ in range(5):
            resposta = self.cliente.post("/perfil/email/codigo", json=corpo, headers=headers)
            self.assertEqual(resposta.status_code, 403)
        self.assert_bloqueado(
            self.cliente.post("/perfil/email/codigo", json=corpo, headers=headers)
        )

    def test_rotas_sem_limite_nao_sao_afetadas(self):
        _, headers = self.criar_usuario_logado("ana@teste.com")
        for _ in range(15):
            self.assertEqual(self.cliente.get("/materias", headers=headers).status_code, 200)


class TesteLimiteDesligadoNosTestes(TesteComBanco):
    """Garante que a TestConfig não bloqueia os demais testes."""

    def test_muitos_logins_seguidos_nao_sao_bloqueados(self):
        for _ in range(15):
            resposta = self.cliente.post(
                "/auth/login", json={"email": "ninguem@teste.com", "senha": "Errada123"}
            )
            self.assertEqual(resposta.status_code, 401)
