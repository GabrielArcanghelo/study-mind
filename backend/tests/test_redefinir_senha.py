"""
Testes da recuperação de senha: pedido do código, redefinição e queda das sessões antigas.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest -v
"""

import io
import re
import smtplib
import unittest
from contextlib import redirect_stdout
from unittest.mock import patch

from werkzeug.security import check_password_hash

from app.models import CodigoRedefinicaoSenha
from app.services import email_service
from app.routes.auth import MENSAGEM_PEDIDO_RECEBIDO

from tests.base import SENHA_PADRAO, TesteComBanco, relogio_brasilia

EMAIL = "ana@teste.com"
NOVA_SENHA = "novaSenha1"
CODIGO_INVALIDO = {"erro": "Código inválido ou expirado."}
SENHA_ALTERADA = {"erro": "Sua senha foi alterada. Faça login novamente."}


def bearer(token):
    return {"Authorization": "Bearer " + token}


def codigo_errado(codigo):
    return "000000" if codigo != "000000" else "111111"


class RedefinicaoBase(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.registrar(EMAIL)

    def pedir_codigo(self, email=EMAIL):
        """Pede o código. Devolve (resposta, código enviado por e-mail ou None)."""
        with patch("app.services.email_service.enviar_email") as enviar:
            resposta = self.cliente.post("/auth/esqueci-senha", json={"email": email})
        if not enviar.called:
            return resposta, None
        corpo = enviar.call_args.args[2]
        return resposta, re.search(r"\b([0-9]{6})\b", corpo).group(1)

    def redefinir(self, codigo, email=EMAIL, nova_senha=NOVA_SENHA):
        return self.cliente.post(
            "/auth/redefinir-senha",
            json={"email": email, "codigo": codigo, "nova_senha": nova_senha},
        )


class PedirCodigoTest(RedefinicaoBase):
    def test_mesma_resposta_com_ou_sem_conta(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            com_conta, codigo = self.pedir_codigo(EMAIL)
            sem_conta, nada = self.pedir_codigo("ninguem@teste.com")

        self.assertEqual(com_conta.status_code, 200)
        self.assertEqual(sem_conta.status_code, 200)
        self.assertEqual(com_conta.get_json(), {"mensagem": MENSAGEM_PEDIDO_RECEBIDO})
        self.assertEqual(sem_conta.get_json(), com_conta.get_json())
        self.assertIsNotNone(codigo)
        self.assertIsNone(nada)  # sem conta, nada é enviado

    def test_normaliza_email_com_maiusculas_e_espacos_nas_duas_rotas(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            _, codigo = self.pedir_codigo("  ANA@Teste.COM ")
            resposta = self.redefinir(codigo, email=" Ana@TESTE.com  ")

        self.assertIsNotNone(codigo)
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(self.entrar(EMAIL, NOVA_SENHA).status_code, 200)

    def test_email_em_formato_invalido_da_400(self):
        resposta = self.cliente.post("/auth/esqueci-senha", json={"email": "ana@"})

        self.assertEqual(resposta.status_code, 400)
        self.assertEqual(resposta.get_json(), {"erro": "Informe um e-mail válido."})

    def test_guarda_somente_o_hash_do_codigo(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            _, codigo = self.pedir_codigo()

        registro = CodigoRedefinicaoSenha.query.one()
        self.assertNotEqual(registro.codigo_hash, codigo)
        self.assertTrue(check_password_hash(registro.codigo_hash, codigo))

    def test_segundo_pedido_no_mesmo_minuto_nao_envia_nem_troca_o_codigo(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            _, primeiro = self.pedir_codigo()
            resposta, segundo = self.pedir_codigo()
            redefinicao = self.redefinir(primeiro)

        self.assertEqual(resposta.get_json(), {"mensagem": MENSAGEM_PEDIDO_RECEBIDO})
        self.assertIsNone(segundo)
        self.assertEqual(redefinicao.status_code, 200)  # o primeiro continua valendo

    def test_depois_de_um_minuto_envia_e_o_codigo_antigo_deixa_de_valer(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            _, antigo = self.pedir_codigo()
        with relogio_brasilia(2026, 10, 14, 10, 1):
            _, novo = self.pedir_codigo()
            # Chance de 1 em 1 milhão de o sorteio repetir o código: aí não há o que recusar.
            recusado = self.redefinir(antigo) if antigo != novo else None
            aceito = self.redefinir(novo)

        self.assertIsNotNone(novo)
        if recusado is not None:
            self.assertEqual(recusado.get_json(), CODIGO_INVALIDO)
        self.assertEqual(aceito.status_code, 200)
        self.assertEqual(CodigoRedefinicaoSenha.query.count(), 1)

    def test_em_producao_o_trabalho_vai_para_uma_thread(self):
        self.app.config["PROCESSAR_EM_SEGUNDO_PLANO"] = True
        with patch("app.services.redefinicao_senha_service.threading.Thread") as thread, \
                patch("app.services.email_service.enviar_email") as enviar:
            resposta = self.cliente.post("/auth/esqueci-senha", json={"email": EMAIL})

        self.assertEqual(resposta.status_code, 200)
        thread.return_value.start.assert_called_once()
        enviar.assert_not_called()  # nada aconteceu durante a requisição


class RedefinirSenhaTest(RedefinicaoBase):
    def test_codigo_certo_troca_a_senha(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            _, codigo = self.pedir_codigo()
            resposta = self.redefinir(codigo)

        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(self.entrar(EMAIL, NOVA_SENHA).status_code, 200)
        self.assertEqual(self.entrar(EMAIL, SENHA_PADRAO).status_code, 401)

    def test_aceita_com_14_minutos(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            _, codigo = self.pedir_codigo()
        with relogio_brasilia(2026, 10, 14, 10, 14):
            resposta = self.redefinir(codigo)

        self.assertEqual(resposta.status_code, 200)

    def test_recusa_depois_de_15_minutos(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            _, codigo = self.pedir_codigo()
        with relogio_brasilia(2026, 10, 14, 10, 16):
            resposta = self.redefinir(codigo)

        self.assertEqual(resposta.status_code, 400)
        self.assertEqual(resposta.get_json(), CODIGO_INVALIDO)

    def test_codigo_e_de_uso_unico(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            _, codigo = self.pedir_codigo()
            self.redefinir(codigo)
            segunda = self.redefinir(codigo, nova_senha="outraSenha2")

        self.assertEqual(segunda.get_json(), CODIGO_INVALIDO)
        self.assertEqual(self.entrar(EMAIL, NOVA_SENHA).status_code, 200)

    def test_cinco_erros_invalidam_o_codigo(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            _, codigo = self.pedir_codigo()
            for _ in range(5):
                self.redefinir(codigo_errado(codigo))
            resposta = self.redefinir(codigo)

        self.assertEqual(resposta.get_json(), CODIGO_INVALIDO)
        self.assertEqual(self.entrar(EMAIL, SENHA_PADRAO).status_code, 200)

    def test_senha_curta_da_400_e_nao_gasta_tentativa(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            _, codigo = self.pedir_codigo()
            resposta = self.redefinir(codigo_errado(codigo), nova_senha="12345")

        self.assertEqual(resposta.status_code, 400)
        self.assertEqual(resposta.get_json(), {"erro": "A senha deve ter pelo menos 6 caracteres."})
        self.assertEqual(CodigoRedefinicaoSenha.query.one().tentativas, 0)

    def test_codigo_em_formato_invalido_da_400(self):
        for codigo in ["12a456", "12345", "1234567", "١٢٣٤٥٦"]:
            with self.subTest(codigo=codigo):
                resposta = self.redefinir(codigo)

                self.assertEqual(resposta.status_code, 400)
                self.assertEqual(resposta.get_json(), {"erro": "O código deve ter 6 dígitos."})

    def test_email_sem_conta_confere_um_hash_falso(self):
        with patch(
            "app.services.redefinicao_senha_service.check_password_hash", wraps=check_password_hash
        ) as conferir:
            resposta = self.redefinir("123456", email="ninguem@teste.com")

        self.assertEqual(resposta.get_json(), CODIGO_INVALIDO)
        conferir.assert_called_once()  # gastou o mesmo tempo de uma conferência real

    def test_conta_sem_codigo_pedido_tambem_confere_hash_falso(self):
        with patch(
            "app.services.redefinicao_senha_service.check_password_hash", wraps=check_password_hash
        ) as conferir:
            resposta = self.redefinir("123456")

        self.assertEqual(resposta.get_json(), CODIGO_INVALIDO)
        conferir.assert_called_once()


class SessoesAntigasTest(RedefinicaoBase):
    def redefinir_com_codigo(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            _, codigo = self.pedir_codigo()
            self.assertEqual(self.redefinir(codigo).status_code, 200)

    def test_tokens_emitidos_antes_da_troca_sao_recusados(self):
        antigo = self.entrar(EMAIL).get_json()

        self.redefinir_com_codigo()

        acesso = self.cliente.get("/materias", headers=bearer(antigo["token_acesso"]))
        refresh = self.cliente.post("/auth/refresh", headers=bearer(antigo["token_atualizacao"]))
        self.assertEqual(acesso.status_code, 401)
        self.assertEqual(acesso.get_json(), SENHA_ALTERADA)
        self.assertEqual(refresh.status_code, 401)
        self.assertEqual(refresh.get_json(), SENHA_ALTERADA)

    def test_tokens_novos_funcionam_depois_da_troca(self):
        self.redefinir_com_codigo()
        novo = self.entrar(EMAIL, NOVA_SENHA).get_json()

        renovado = self.cliente.post("/auth/refresh", headers=bearer(novo["token_atualizacao"]))

        self.assertEqual(self.cliente.get("/materias", headers=bearer(novo["token_acesso"])).status_code, 200)
        self.assertEqual(renovado.status_code, 200)
        token_renovado = renovado.get_json()["token_acesso"]
        self.assertEqual(self.cliente.get("/materias", headers=bearer(token_renovado)).status_code, 200)

    def test_quem_nunca_trocou_a_senha_continua_logado(self):
        _, headers = self.criar_usuario_logado("bia@teste.com")

        self.assertEqual(self.cliente.get("/materias", headers=headers).status_code, 200)


class EmailServiceTest(TesteComBanco):
    def usar_smtp(self):
        self.app.config.update(EMAIL_MODO="smtp", SMTP_USUARIO="app@gmail.com", SMTP_SENHA="senha-de-app")

    def test_modo_simulado_imprime_no_terminal(self):
        saida = io.StringIO()
        with redirect_stdout(saida):
            email_service.enviar_email("ana@teste.com", "Assunto", "Seu código é 123456")

        self.assertIn("[E-MAIL SIMULADO]", saida.getvalue())
        self.assertIn("123456", saida.getvalue())

    def test_modo_smtp_usa_starttls_login_e_envio(self):
        self.usar_smtp()
        with patch("app.services.email_service.smtplib.SMTP") as smtp:
            email_service.enviar_email("ana@teste.com", "Assunto", "Corpo")

        smtp.assert_called_once_with("smtp.gmail.com", 587, timeout=10)
        servidor = smtp.return_value.__enter__.return_value
        servidor.starttls.assert_called_once()
        servidor.login.assert_called_once_with("app@gmail.com", "senha-de-app")
        servidor.send_message.assert_called_once()

    def test_falha_do_smtp_nao_muda_a_resposta(self):
        self.registrar(EMAIL)
        self.usar_smtp()
        falha = smtplib.SMTPAuthenticationError(535, b"credenciais recusadas")
        with patch("app.services.email_service.smtplib.SMTP", side_effect=falha), \
                self.assertLogs(self.app.logger, level="ERROR"):
            resposta = self.cliente.post("/auth/esqueci-senha", json={"email": EMAIL})

        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(resposta.get_json(), {"mensagem": MENSAGEM_PEDIDO_RECEBIDO})


if __name__ == "__main__":
    unittest.main()
