"""
Testes das rotas de autenticação: validação do cadastro e normalização do e-mail.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest -v
"""

import unittest

from app.models import Usuario
from app.routes.auth import normalizar_email

from tests.base import TesteComBanco


class NormalizarEmailTest(unittest.TestCase):
    def test_remove_espacos_e_poe_em_minusculas(self):
        self.assertEqual(normalizar_email("  Maria@Exemplo.COM "), "maria@exemplo.com")

    def test_email_ja_normalizado_nao_muda(self):
        self.assertEqual(normalizar_email("maria@exemplo.com"), "maria@exemplo.com")


class RegistrarTest(TesteComBanco):
    def test_cadastro_valido_salva_nome_e_email_sem_espacos(self):
        resposta = self.registrar(" ana@teste.com ", senha="123456", nome=" Ana ")

        self.assertEqual(resposta.status_code, 201)
        usuario = resposta.get_json()["usuario"]
        self.assertEqual(usuario["nome"], "Ana")
        self.assertEqual(usuario["email"], "ana@teste.com")

    def test_recusa_emails_em_formato_invalido(self):
        for email in ["ana", "ana@", "ana@teste", "a na@teste.com", "@teste.com"]:
            with self.subTest(email=email):
                resposta = self.registrar(email)

                self.assertEqual(resposta.status_code, 400)
                self.assertEqual(resposta.get_json(), {"erro": "Informe um e-mail válido."})

    def test_recusa_senha_com_menos_de_6_caracteres(self):
        resposta = self.registrar("x@teste.com", senha="12345")

        self.assertEqual(resposta.status_code, 400)
        self.assertEqual(
            resposta.get_json(), {"erro": "A senha deve ter pelo menos 6 caracteres."}
        )

    def test_email_que_nao_e_texto_da_400_e_nao_500(self):
        resposta = self.cliente.post(
            "/auth/registrar", json={"nome": "X", "email": 123, "senha": "123456"}
        )

        self.assertEqual(resposta.status_code, 400)
        self.assertIn("erro", resposta.get_json())

    def test_campo_ausente_da_400(self):
        resposta = self.cliente.post("/auth/registrar", json={"nome": "X", "email": "x@teste.com"})

        self.assertEqual(resposta.status_code, 400)
        self.assertIn("obrigatórios", resposta.get_json()["erro"])

    def test_salva_email_em_minusculas(self):
        resposta = self.registrar("  Maria@Exemplo.COM ")

        self.assertEqual(resposta.status_code, 201)
        self.assertEqual(resposta.get_json()["usuario"]["email"], "maria@exemplo.com")
        self.assertEqual(Usuario.query.one().email, "maria@exemplo.com")

    def test_recusa_email_duplicado_com_espacos(self):
        self.registrar("ana@teste.com")

        resposta = self.registrar("  ana@teste.com")

        self.assertEqual(resposta.status_code, 409)

    def test_recusa_mesmo_email_com_outra_caixa(self):
        self.registrar("maria@exemplo.com")

        resposta = self.registrar("MARIA@Exemplo.com")

        self.assertEqual(resposta.status_code, 409)
        self.assertEqual(
            resposta.get_json(), {"erro": "Já existe um usuário cadastrado com esse email."}
        )
        self.assertEqual(Usuario.query.count(), 1)


class LoginTest(TesteComBanco):
    def test_aceita_email_com_maiusculas_e_espacos(self):
        self.registrar("maria@exemplo.com")

        resposta = self.entrar("  MARIA@Exemplo.Com ")

        self.assertEqual(resposta.status_code, 200)
        corpo = resposta.get_json()
        self.assertIn("token_acesso", corpo)
        self.assertIn("token_atualizacao", corpo)
        self.assertEqual(corpo["usuario"]["email"], "maria@exemplo.com")

    def test_funciona_para_quem_se_cadastrou_com_maiusculas(self):
        self.registrar("Maria@Exemplo.com")

        resposta = self.entrar("maria@exemplo.com")

        self.assertEqual(resposta.status_code, 200)

    def test_senha_errada_continua_401(self):
        self.registrar("maria@exemplo.com")

        resposta = self.entrar("MARIA@exemplo.com", senha="errada")

        self.assertEqual(resposta.status_code, 401)
        self.assertEqual(resposta.get_json(), {"erro": "Email ou senha inválidos."})

    def test_recusa_email_que_nao_e_texto(self):
        resposta = self.cliente.post("/auth/login", json={"email": 123, "senha": "segredo123"})

        self.assertEqual(resposta.status_code, 400)
        self.assertEqual(
            resposta.get_json(), {"erro": "Os campos email e senha devem ser texto."}
        )


if __name__ == "__main__":
    unittest.main()
