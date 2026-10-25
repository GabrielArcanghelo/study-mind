"""
Testes do orçamento de tempo do chat (B2).

Nenhum teste vai à rede nem espera de verdade: requests.post, time.sleep e
time.monotonic são simulados por um relógio falso. Garante-se que uma mensagem
do chat, somando todas as idas ao Gemini (rodadas de function calling e
gerações internas), nunca passa de ORCAMENTO_CHAT_SEGUNDOS — e portanto fica
abaixo dos 120 s que o app espera.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_chat_orcamento_tempo -v
"""

from unittest.mock import MagicMock, patch

from app.services import gemini_service
from app.services.gemini_service import ErroGeracaoIA, conversar, orcamento_de_tempo

from tests.base import TesteComBanco

TIMEOUT_DO_APP_SEGUNDOS = 120

PEDIDO_DE_FUNCAO = {
    "candidates": [{"content": {"role": "model", "parts": [
        {"functionCall": {"name": "qualquer", "args": {}}},
    ]}}],
}
RESPOSTA_FINAL = {
    "candidates": [{"content": {"role": "model", "parts": [{"text": "Olá!"}]}}],
}
LISTA_JSON = {
    "candidates": [{"content": {"parts": [{"text": "[]"}]}}],
}


class RelogioFalso:
    """Tempo simulado: o `post` falso gasta o timeout inteiro, como no pior caso."""

    def __init__(self, respostas):
        self.agora = 0.0
        self.timeouts = []
        self._respostas = list(respostas)
        self.chamadas = 0

    def monotonic(self):
        return self.agora

    def sleep(self, segundos):
        self.agora += segundos

    def post(self, url, headers=None, json=None, timeout=None):
        self.chamadas += 1
        conexao, leitura = timeout
        self.timeouts.append((conexao, leitura))
        self.agora += conexao + leitura  # pior caso: usa tudo o que podia
        corpo = self._respostas.pop(0) if self._respostas else PEDIDO_DE_FUNCAO
        resposta = MagicMock()
        resposta.status_code = 200
        resposta.json.return_value = corpo
        return resposta


class OrcamentoDeTempoTest(TesteComBanco):
    def rodar(self, relogio, funcao):
        with patch("app.services.gemini_service.time.monotonic", relogio.monotonic), \
                patch("app.services.gemini_service.time.sleep", relogio.sleep), \
                patch("app.services.gemini_service.requests.post", relogio.post):
            return funcao()

    def test_sem_orcamento_mantem_os_timeouts_normais(self):
        relogio = RelogioFalso([LISTA_JSON])
        self.rodar(relogio, lambda: gemini_service.gerar_questionario("Frações", None, 3))
        self.assertEqual(relogio.timeouts, [(5, 40)])

    def test_timeout_e_o_menor_entre_40_e_o_tempo_restante(self):
        relogio = RelogioFalso([LISTA_JSON, LISTA_JSON, LISTA_JSON])

        def tres_geracoes():
            with orcamento_de_tempo(100):
                for _ in range(3):
                    gemini_service.gerar_flashcards("Frações", None, 3)

        self.rodar(relogio, tres_geracoes)
        # 1ª: (5, 40) -> gasta 45 s | 2ª: restam 55 -> (5, 40) -> gasta 45 s
        # 3ª: restam 10 -> conexão 5, leitura 5 (nunca mais que o restante)
        self.assertEqual(relogio.timeouts, [(5, 40), (5, 40), (5, 5)])
        self.assertLessEqual(relogio.agora, 100)

    def test_orcamento_esgotado_nao_chama_o_gemini(self):
        relogio = RelogioFalso([LISTA_JSON])

        def esgotado():
            with orcamento_de_tempo(100):
                relogio.agora = 100  # tempo todo gasto
                gemini_service.gerar_questionario("Frações", None, 3)

        with self.assertRaises(ErroGeracaoIA):
            self.rodar(relogio, esgotado)
        self.assertEqual(relogio.chamadas, 0)

    def test_espera_do_retry_nao_estoura_o_orcamento(self):
        relogio = RelogioFalso([])
        resposta_503 = MagicMock(status_code=503, text="sobrecarregado")

        def post_503(*args, **kwargs):
            relogio.chamadas += 1
            relogio.agora += 7  # a 1ª tentativa gasta 7 s do orçamento de 8 s
            return resposta_503

        relogio.post = post_503

        def sempre_503():
            with orcamento_de_tempo(8):  # sobra 1 s, menos que a espera de 2 s
                gemini_service._post_gemini({})

        with self.assertRaises(ErroGeracaoIA):
            self.rodar(relogio, sempre_503)
        self.assertEqual(relogio.chamadas, 1)  # não esperou nem tentou de novo
        self.assertEqual(relogio.agora, 7)

    def test_pior_caso_do_chat_fica_abaixo_de_120_s(self):
        # A IA pede função em toda rodada e cada ida ao Gemini gasta o timeout todo.
        relogio = RelogioFalso([])

        def executar_funcao(nome, args):
            return {"ok": True}

        with self.assertRaises(ErroGeracaoIA):
            self.rodar(relogio, lambda: conversar(
                [{"role": "user", "parts": [{"text": "oi"}]}], "sistema", [], executar_funcao,
            ))
        self.assertLessEqual(relogio.agora, gemini_service.ORCAMENTO_CHAT_SEGUNDOS)
        self.assertLess(relogio.agora, TIMEOUT_DO_APP_SEGUNDOS)

    def _geracao_fora_do_chat_usa_timeout_normal(self):
        relogio = RelogioFalso([LISTA_JSON])
        self.assertIsNone(gemini_service._prazo.get())
        self.rodar(relogio, lambda: gemini_service.gerar_flashcards("Frações", None, 3))
        self.assertEqual(relogio.timeouts, [(5, 40)])

    def test_prazo_e_restaurado_apos_mensagem_com_sucesso(self):
        relogio = RelogioFalso([RESPOSTA_FINAL])
        self.rodar(relogio, lambda: conversar(
            [{"role": "user", "parts": [{"text": "oi"}]}], "sistema", [], lambda n, a: {},
        ))
        self._geracao_fora_do_chat_usa_timeout_normal()

    def test_prazo_e_restaurado_apos_mensagem_com_erro(self):
        relogio = RelogioFalso([])  # a IA pede função sem parar -> estoura o orçamento

        with self.assertRaises(ErroGeracaoIA):
            self.rodar(relogio, lambda: conversar(
                [{"role": "user", "parts": [{"text": "oi"}]}], "sistema", [], lambda n, a: {},
            ))
        self._geracao_fora_do_chat_usa_timeout_normal()

    def test_prazo_e_restaurado_quando_a_funcao_levanta_excecao_inesperada(self):
        relogio = RelogioFalso([PEDIDO_DE_FUNCAO])

        def quebra(nome, args):
            raise KeyboardInterrupt  # não é Exception: passa direto pelo except da função

        with self.assertRaises(KeyboardInterrupt):
            self.rodar(relogio, lambda: conversar(
                [{"role": "user", "parts": [{"text": "oi"}]}], "sistema", [], quebra,
            ))
        self._geracao_fora_do_chat_usa_timeout_normal()

    def test_geracao_interna_consome_o_mesmo_orcamento(self):
        # Rodada 1: IA pede função; a função gera um questionário (outra ida ao
        # Gemini, dentro do mesmo orçamento); rodada 2: resposta final.
        relogio = RelogioFalso([PEDIDO_DE_FUNCAO, LISTA_JSON, RESPOSTA_FINAL])

        def executar_funcao(nome, args):
            return {"questoes": gemini_service.gerar_questionario("Frações", None, 2)}

        texto, funcoes, _ = self.rodar(relogio, lambda: conversar(
            [{"role": "user", "parts": [{"text": "questões"}]}], "sistema", [], executar_funcao,
        ))
        self.assertEqual(texto, "Olá!")
        self.assertEqual(funcoes, ["qualquer"])
        # 1ª (rodada 1): (5, 40) -> 45 s | geração interna: restam 55 -> (5, 40) -> 45 s
        # 2ª (rodada 2): restam 10 -> (5, 5)
        self.assertEqual(relogio.timeouts, [(5, 40), (5, 40), (5, 5)])
