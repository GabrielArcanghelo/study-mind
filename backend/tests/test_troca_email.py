"""
Testes da troca de e-mail no Perfil (US04, RN02): pedido do código com a senha
atual, confirmação com o código enviado ao e-mail novo e o que acontece depois.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_troca_email -v
"""

import re
from unittest.mock import patch

from app.extensions import db
from app.models import CodigoRedefinicaoSenha, CodigoTrocaEmail, Usuario

from tests.base import SENHA_PADRAO, TesteComBanco, relogio_brasilia

EMAIL = "ana@teste.com"
EMAIL_NOVO = "ana.nova@teste.com"
CODIGO_INVALIDO = "Código inválido ou expirado."
EMAIL_EM_USO = "Já existe um usuário cadastrado com esse email."


def codigo_errado(codigo):
    return "000000" if codigo != "000000" else "111111"


class TrocaEmailBase(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_usuario, self.headers = self.criar_usuario_logado(EMAIL)

    def pedir_codigo(self, novo_email=EMAIL_NOVO, senha=SENHA_PADRAO):
        """Pede o código. Devolve (resposta, código enviado ou None, chamadas de envio)."""
        with patch("app.services.email_service.enviar_email") as enviar:
            resposta = self.cliente.post(
                "/perfil/email/codigo",
                json={"novo_email": novo_email, "senha_atual": senha},
                headers=self.headers,
            )
        if not enviar.called:
            return resposta, None, enviar
        corpo = enviar.call_args.args[2]
        return resposta, re.search(r"\b([0-9]{6})\b", corpo).group(1), enviar

    def confirmar(self, codigo):
        """Confirma o código. Devolve (resposta, chamadas de envio)."""
        with patch("app.services.email_service.enviar_email") as enviar:
            resposta = self.cliente.put("/perfil/email", json={"codigo": codigo}, headers=self.headers)
        return resposta, enviar

    def assertErro(self, resposta, status, mensagem=None):
        self.assertEqual(resposta.status_code, status, resposta.get_data(as_text=True))
        if mensagem is not None:
            self.assertEqual(resposta.get_json(), {"erro": mensagem})


class PedirCodigoTest(TrocaEmailBase):
    def test_envia_o_codigo_para_o_email_novo_e_guarda_so_o_hash(self):
        with relogio_brasilia(2026, 11, 9, 10, 0):
            resposta, codigo, enviar = self.pedir_codigo()

        self.assertEqual(resposta.status_code, 200)
        self.assertIn(EMAIL_NOVO, resposta.get_json()["mensagem"])
        self.assertEqual(enviar.call_args.args[0], EMAIL_NOVO)
        registro = CodigoTrocaEmail.query.one()
        self.assertEqual(registro.email_novo, EMAIL_NOVO)
        self.assertNotEqual(registro.codigo_hash, codigo)
        # O e-mail só muda depois da confirmação.
        self.assertEqual(db.session.get(Usuario, self.id_usuario).email, EMAIL)

    def test_email_novo_e_normalizado(self):
        with relogio_brasilia(2026, 11, 9, 10, 0):
            resposta, _, enviar = self.pedir_codigo("  Ana.Nova@Teste.COM ")
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(enviar.call_args.args[0], EMAIL_NOVO)

    def test_senha_errada_responde_403_sem_enviar(self):
        resposta, codigo, _ = self.pedir_codigo(senha="errada123")
        self.assertErro(resposta, 403, "Senha atual incorreta.")
        self.assertIsNone(codigo)
        self.assertEqual(CodigoTrocaEmail.query.count(), 0)

    def test_email_de_outra_conta_responde_409(self):
        self.registrar(EMAIL_NOVO)
        resposta, codigo, _ = self.pedir_codigo()
        self.assertErro(resposta, 409, EMAIL_EM_USO)
        self.assertIsNone(codigo)

    def test_senha_e_conferida_antes_de_dizer_se_o_email_esta_em_uso(self):
        self.registrar(EMAIL_NOVO)
        resposta, _, _ = self.pedir_codigo(senha="errada123")
        self.assertErro(resposta, 403)

    def test_erros_de_formato(self):
        casos = [
            ({"novo_email": EMAIL_NOVO}, "Os campos novo_email e senha_atual são obrigatórios."),
            ({"novo_email": 123, "senha_atual": SENHA_PADRAO}, "Os campos novo_email e senha_atual devem ser texto."),
            ({"novo_email": "sem-arroba", "senha_atual": SENHA_PADRAO}, "Informe um e-mail válido."),
            ({"novo_email": "a" * 141 + "@teste.com", "senha_atual": SENHA_PADRAO}, "Informe um e-mail válido."),
            ({"novo_email": " ANA@teste.com", "senha_atual": SENHA_PADRAO}, "O novo e-mail é igual ao atual."),
        ]
        for corpo, mensagem in casos:
            with self.subTest(corpo=corpo):
                resposta = self.cliente.post("/perfil/email/codigo", json=corpo, headers=self.headers)
                self.assertErro(resposta, 400, mensagem)

    def test_sem_token_responde_401(self):
        resposta = self.cliente.post(
            "/perfil/email/codigo", json={"novo_email": EMAIL_NOVO, "senha_atual": SENHA_PADRAO}
        )
        self.assertEqual(resposta.status_code, 401)

    def test_um_codigo_por_minuto(self):
        with relogio_brasilia(2026, 11, 9, 10, 0):
            self.pedir_codigo()
        with relogio_brasilia(2026, 11, 9, 10, 0):
            resposta, codigo, _ = self.pedir_codigo()
        self.assertErro(resposta, 429, "Aguarde 1 minuto para pedir outro código.")
        self.assertIsNone(codigo)

        with relogio_brasilia(2026, 11, 9, 10, 1):
            resposta, codigo, _ = self.pedir_codigo()
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(CodigoTrocaEmail.query.count(), 1)  # o pedido novo substitui o anterior


class ConfirmarTrocaTest(TrocaEmailBase):
    def pedir(self):
        with relogio_brasilia(2026, 11, 9, 10, 0):
            _, codigo, _ = self.pedir_codigo()
        return codigo

    def test_codigo_certo_troca_o_email_e_avisa_o_antigo(self):
        codigo = self.pedir()
        with relogio_brasilia(2026, 11, 9, 10, 5):
            resposta, enviar = self.confirmar(codigo)

        self.assertEqual(resposta.status_code, 200, resposta.get_json())
        self.assertEqual(resposta.get_json()["usuario"]["email"], EMAIL_NOVO)
        self.assertEqual(db.session.get(Usuario, self.id_usuario).email, EMAIL_NOVO)
        self.assertEqual(enviar.call_args.args[0], EMAIL)  # aviso ao e-mail antigo
        self.assertIn(EMAIL_NOVO, enviar.call_args.args[2])

    def test_sessoes_continuam_e_o_login_passa_a_ser_pelo_email_novo(self):
        codigo = self.pedir()
        with relogio_brasilia(2026, 11, 9, 10, 5):
            self.confirmar(codigo)

        # O token identifica o aluno pelo id: continua valendo.
        self.assertEqual(self.cliente.get("/perfil", headers=self.headers).get_json()["email"], EMAIL_NOVO)
        self.assertEqual(self.entrar(EMAIL_NOVO).status_code, 200)
        self.assertEqual(self.entrar(EMAIL).status_code, 401)

    def test_codigo_errado_conta_tentativa_e_5_erros_bloqueiam(self):
        codigo = self.pedir()
        with relogio_brasilia(2026, 11, 9, 10, 5):
            for _ in range(5):
                resposta, _ = self.confirmar(codigo_errado(codigo))
                self.assertErro(resposta, 400, CODIGO_INVALIDO)
            resposta, _ = self.confirmar(codigo)
        self.assertErro(resposta, 400, CODIGO_INVALIDO)
        self.assertEqual(db.session.get(Usuario, self.id_usuario).email, EMAIL)

    def test_codigo_expira_em_15_minutos(self):
        codigo = self.pedir()
        with relogio_brasilia(2026, 11, 9, 10, 16):
            resposta, _ = self.confirmar(codigo)
        self.assertErro(resposta, 400, CODIGO_INVALIDO)

    def test_codigo_e_de_uso_unico(self):
        codigo = self.pedir()
        with relogio_brasilia(2026, 11, 9, 10, 5):
            self.confirmar(codigo)
            resposta, _ = self.confirmar(codigo)
        self.assertErro(resposta, 400, CODIGO_INVALIDO)

    def test_sem_pedido_o_codigo_e_invalido(self):
        resposta, _ = self.confirmar("123456")
        self.assertErro(resposta, 400, CODIGO_INVALIDO)

    def test_formato_errado_nao_gasta_tentativa(self):
        self.pedir()
        for codigo in ("12345", "abcdef", "١٢٣٤٥٦", 123456, ""):
            with self.subTest(codigo=codigo), relogio_brasilia(2026, 11, 9, 10, 5):
                resposta, _ = self.confirmar(codigo)
                self.assertEqual(resposta.status_code, 400)
        self.assertEqual(CodigoTrocaEmail.query.one().tentativas, 0)

    def test_email_ocupado_depois_do_pedido_responde_409(self):
        codigo = self.pedir()
        self.registrar(EMAIL_NOVO)
        with relogio_brasilia(2026, 11, 9, 10, 5):
            resposta, _ = self.confirmar(codigo)
        self.assertErro(resposta, 409, EMAIL_EM_USO)
        self.assertEqual(db.session.get(Usuario, self.id_usuario).email, EMAIL)

    def test_codigo_de_esqueci_a_senha_pendente_deixa_de_valer(self):
        with relogio_brasilia(2026, 11, 9, 9, 50), patch("app.services.email_service.enviar_email"):
            self.cliente.post("/auth/esqueci-senha", json={"email": EMAIL})
        self.assertEqual(CodigoRedefinicaoSenha.query.count(), 1)

        codigo = self.pedir()
        with relogio_brasilia(2026, 11, 9, 10, 5):
            self.confirmar(codigo)
        self.assertEqual(CodigoRedefinicaoSenha.query.count(), 0)

    def test_falha_no_envio_do_aviso_nao_desfaz_a_troca(self):
        codigo = self.pedir()
        with relogio_brasilia(2026, 11, 9, 10, 5), patch(
            "app.services.email_service.enviar_email", side_effect=RuntimeError("SMTP fora")
        ), self.assertLogs(self.app.logger, level="ERROR"):
            resposta = self.cliente.put("/perfil/email", json={"codigo": codigo}, headers=self.headers)
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(db.session.get(Usuario, self.id_usuario).email, EMAIL_NOVO)


class ExcluirContaTest(TrocaEmailBase):
    def test_excluir_conta_apaga_os_codigos_de_troca(self):
        with relogio_brasilia(2026, 11, 9, 10, 0):
            self.pedir_codigo()
        resposta = self.cliente.delete("/perfil", json={"senha": SENHA_PADRAO}, headers=self.headers)
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(CodigoTrocaEmail.query.count(), 0)
