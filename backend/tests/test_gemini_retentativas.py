"""
Testes das retentativas e do timeout da chamada ao Gemini.

Nenhum teste vai à rede: requests.post e time.sleep são simulados. O que se
garante aqui é que uma geração nunca passa de ~90 s, para o app (que espera
120 s nas rotas de IA) sempre receber a resposta do back-end antes de desistir.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_gemini_retentativas -v
"""

from unittest.mock import MagicMock, patch

import requests

from app.services import gemini_service
from app.services.gemini_service import ErroGeracaoIA, _post_gemini

from tests.base import TesteComBanco

TIMEOUT_DO_APP_SEGUNDOS = 120


def resposta_falsa(status, corpo=None):
    resposta = MagicMock()
    resposta.status_code = status
    resposta.json.return_value = corpo or {}
    resposta.text = "erro simulado"
    return resposta


@patch("app.services.gemini_service.time.sleep")
@patch("app.services.gemini_service.requests.post")
class RetentativasTest(TesteComBanco):
    def test_dois_503_seguidos_desiste_apos_duas_tentativas(self, post, sleep):
        post.return_value = resposta_falsa(503)
        with self.assertRaises(ErroGeracaoIA):
            _post_gemini({})
        self.assertEqual(post.call_count, 2)
        sleep.assert_called_once_with(2)

    def test_503_e_depois_200_devolve_o_resultado(self, post, sleep):
        post.side_effect = [resposta_falsa(503), resposta_falsa(200, {"ok": True})]
        self.assertEqual(_post_gemini({}), {"ok": True})
        self.assertEqual(post.call_count, 2)

    def test_timeout_nao_tenta_de_novo(self, post, sleep):
        post.side_effect = requests.Timeout("demorou")
        with self.assertRaises(ErroGeracaoIA):
            _post_gemini({})
        self.assertEqual(post.call_count, 1)
        sleep.assert_not_called()

    def test_erro_definitivo_nao_tenta_de_novo(self, post, sleep):
        post.return_value = resposta_falsa(400)
        with self.assertRaises(ErroGeracaoIA):
            _post_gemini({})
        self.assertEqual(post.call_count, 1)

    def test_timeout_e_passado_como_conexao_e_leitura(self, post, sleep):
        post.return_value = resposta_falsa(200, {})
        _post_gemini({})
        self.assertEqual(post.call_args.kwargs["timeout"], (5, 40))


class PiorCasoTest(TesteComBanco):
    def test_pior_caso_fica_abaixo_do_timeout_do_app(self):
        g = gemini_service
        esperas = sum(g.ESPERA_INICIAL_SEGUNDOS * t for t in range(1, g.MAX_TENTATIVAS))
        pior_caso = g.MAX_TENTATIVAS * (g.TIMEOUT_CONEXAO_SEGUNDOS + g.TIMEOUT_LEITURA_SEGUNDOS) + esperas
        self.assertLessEqual(pior_caso, 92)
        self.assertLess(pior_caso, TIMEOUT_DO_APP_SEGUNDOS)
