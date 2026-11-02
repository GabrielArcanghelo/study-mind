"""
Testes da configuração de teste: o .env nunca pode vazar para os testes.

Estes testes rodam no mesmo processo em que app/config.py já chamou
load_dotenv(), ou seja, com as variáveis do .env real carregadas.
"""

import unittest

from app import scheduler
from app.config import Config, ConfigBase, TestConfig

from tests.base import TesteComBanco


def chaves_de(classe):
    """Chaves de configuração (em maiúsculas) definidas na própria classe."""
    return {nome for nome in vars(classe) if nome.isupper()}


class TestConfigTest(unittest.TestCase):
    def test_nao_herda_da_config_real(self):
        # Se herdasse, toda chave não sobrescrita viria do .env sem aviso.
        self.assertFalse(issubclass(TestConfig, Config))

    def test_define_toda_chave_que_a_config_le_do_ambiente(self):
        # Quem adicionar uma chave nova em Config precisa dar um valor fixo a ela aqui.
        faltando = chaves_de(Config) - chaves_de(TestConfig)

        self.assertEqual(faltando, set(), f"Defina na TestConfig: {sorted(faltando)}")

    def test_config_base_nao_tem_valores_do_ambiente(self):
        # A ConfigBase é herdada pela TestConfig, então só pode ter constantes.
        self.assertEqual(chaves_de(ConfigBase) & chaves_de(Config), set())


class AppDeTesteTest(TesteComBanco):
    def test_usa_valores_fixos_de_teste(self):
        config = self.app.config

        self.assertTrue(self.app.testing)
        self.assertEqual(config["SQLALCHEMY_DATABASE_URI"], "sqlite:///:memory:")
        self.assertEqual(config["JWT_SECRET_KEY"], TestConfig.JWT_SECRET_KEY)
        self.assertIsNone(config["GEMINI_API_KEY"])
        self.assertIsNone(config["GEMINI_MODEL"])
        self.assertFalse(config["ATIVAR_AGENDADOR"])
        self.assertEqual(config["EMAIL_MODO"], "simulado")
        self.assertEqual(config["PUSH_MODO"], "simulado")
        self.assertIsNone(config["FIREBASE_CREDENCIAIS"])
        self.assertFalse(config["PROCESSAR_EM_SEGUNDO_PLANO"])

    def test_agendador_nao_e_iniciado(self):
        self.assertIsNone(scheduler._agendador)


if __name__ == "__main__":
    unittest.main()
