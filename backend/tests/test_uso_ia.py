"""
Testes da cota individual de uso da IA.

- Cota diária por aluno nas quatro rotas de IA (chat, PDF, flashcards e
  questionário), com reserva atômica e devolução quando a IA falha.
- Teto diário do servidor inteiro (LIMITE_GLOBAL_DIARIO_IA).
- Tokens somados ao dia do aluno.
- Limites por minuto (por aluno e global), que respondem 503.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_uso_ia -v
"""

from datetime import date
from unittest.mock import MagicMock, patch

from app import create_app
from app.config import TestConfig
from app.extensions import db, limiter
from app.models import Flashcard, UsoIA
from app.services.gemini_service import ErroGeracaoIA, MENSAGEM_IA_INDISPONIVEL
from app.services.uso_ia_service import (
    MENSAGEM_LIMITE_GLOBAL, LimiteIAAtingido, devolver_uso, reservar_uso, uso_de_hoje,
)
from app.utils.limite_ia import MENSAGEM_RAJADA_ALUNO, MENSAGEM_RAJADA_GLOBAL

from tests.base import TesteComBanco, relogio_brasilia

FLASHCARDS = "app.routes.flashcards.gerar_flashcards"
QUESTIONARIO = "app.routes.questionarios.gerar_questionario"
CHAT = "app.routes.chat.responder"

CARTOES = [{"pergunta": "P", "resposta": "R"}]
QUESTOES = [{
    "enunciado": "Q", "alternativas": ["A", "B", "C", "D"], "alternativa_correta": "A", "explicacao": "E",
}]


class TesteComAlunoEAssunto(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_usuario, self.headers = self.criar_usuario_logado()
        self.id_materia, self.id_assunto = self.criar_materia_e_assunto(self.headers)

    def url(self, recurso):
        return f"/materias/{self.id_materia}/assuntos/{self.id_assunto}/{recurso}/gerar"

    def gerar_flashcards(self, headers=None, **corpo):
        return self.cliente.post(self.url("flashcards"), json={"quantidade": 1, **corpo},
                                 headers=headers or self.headers)

    def gerar_questionario(self, headers=None, **corpo):
        return self.cliente.post(self.url("questionarios"), json={"quantidade": 1, **corpo},
                                 headers=headers or self.headers)

    def gastar(self, usos, id_usuario=None):
        db.session.add(UsoIA(id_usuario=id_usuario or self.id_usuario, total_requisicoes=usos,
                             tokens_utilizados=0))
        db.session.commit()

    def assertErro(self, resposta, status, trecho):
        self.assertEqual(resposta.status_code, status, resposta.get_json())
        self.assertIn(trecho, resposta.get_json()["erro"])


class CotaDiariaNasGeracoesTest(TesteComAlunoEAssunto):
    def test_gerar_flashcards_e_questionario_contam_um_uso_cada(self):
        with patch(FLASHCARDS, return_value=CARTOES):
            self.assertEqual(self.gerar_flashcards().status_code, 201)
        self.assertEqual(uso_de_hoje(self.id_usuario), 1)

        with patch(QUESTIONARIO, return_value=QUESTOES):
            self.assertEqual(self.gerar_questionario().status_code, 201)
        self.assertEqual(uso_de_hoje(self.id_usuario), 2)

    def test_limite_atingido_e_429_sem_chamar_a_ia(self):
        self.gastar(30)
        casos = (("flashcards", FLASHCARDS, self.gerar_flashcards),
                 ("questionário", QUESTIONARIO, self.gerar_questionario))
        for nome, alvo, gerar in casos:
            with self.subTest(nome), patch(alvo) as ia:
                self.assertErro(gerar(), 429, "Você atingiu o limite de 30 usos da IA por dia.")
                ia.assert_not_called()
        self.assertEqual(Flashcard.query.count(), 0)

    def test_falha_da_ia_devolve_o_uso(self):
        with patch(FLASHCARDS, side_effect=ErroGeracaoIA("fora do ar")):
            resposta = self.gerar_flashcards()
        self.assertEqual(resposta.status_code, 502)
        self.assertEqual(resposta.get_json(), {"erro": MENSAGEM_IA_INDISPONIVEL})
        self.assertEqual(uso_de_hoje(self.id_usuario), 0)

    def test_erro_inesperado_ao_salvar_tambem_devolve_o_uso(self):
        with patch(QUESTIONARIO, return_value=QUESTOES), \
                patch("app.routes.questionarios.filtrar_questoes_validas", side_effect=RuntimeError("bug")):
            resposta = self.gerar_questionario()
        self.assertEqual(resposta.status_code, 500)
        self.assertEqual(uso_de_hoje(self.id_usuario), 0)

    def test_pedido_invalido_nao_gasta_uso(self):
        with patch(FLASHCARDS) as ia:
            self.assertEqual(self.gerar_flashcards(quantidade=0).status_code, 400)
        ia.assert_not_called()
        self.assertEqual(uso_de_hoje(self.id_usuario), 0)

    def test_as_quatro_rotas_dividem_o_mesmo_contador(self):
        self.gastar(29)
        with patch(QUESTIONARIO, return_value=QUESTOES):
            self.assertEqual(self.gerar_questionario().status_code, 201)

        with patch(FLASHCARDS) as ia:
            self.assertEqual(self.gerar_flashcards().status_code, 429)
        ia.assert_not_called()

        conversa = self.cliente.post("/chat/conversas", json={}, headers=self.headers).get_json()
        resposta = self.cliente.post(f"/chat/conversas/{conversa['id']}/mensagens",
                                     json={"conteudo": "oi"}, headers=self.headers)
        self.assertErro(resposta, 429, "usos da IA por dia")

    def test_cota_de_um_aluno_nao_afeta_o_outro(self):
        self.gastar(30)
        _, headers_b = self.criar_usuario_logado("bia@teste.com")
        id_materia_b, id_assunto_b = self.criar_materia_e_assunto(headers_b)
        with patch(FLASHCARDS, return_value=CARTOES):
            resposta = self.cliente.post(
                f"/materias/{id_materia_b}/assuntos/{id_assunto_b}/flashcards/gerar",
                json={"quantidade": 1}, headers=headers_b,
            )
        self.assertEqual(resposta.status_code, 201)


class CotaDiariaNoChatTest(TesteComAlunoEAssunto):
    def enviar(self):
        conversa = self.cliente.post("/chat/conversas", json={}, headers=self.headers).get_json()
        return self.cliente.post(f"/chat/conversas/{conversa['id']}/mensagens",
                                 json={"conteudo": "oi"}, headers=self.headers)

    def test_falha_do_chat_devolve_o_uso(self):
        with patch(CHAT, side_effect=ErroGeracaoIA("fora do ar")):
            self.assertEqual(self.enviar().status_code, 502)
        self.assertEqual(uso_de_hoje(self.id_usuario), 0)

    def test_resposta_informa_o_uso_ja_contando_a_mensagem(self):
        self.gastar(4)
        resposta_ia = MagicMock(id=1, papel=MagicMock(value="assistente"), conteudo="Olá", intencao=None)
        with patch(CHAT, return_value=(resposta_ia, None, 0)), \
                patch("app.routes.chat._serializar_mensagem", return_value={}):
            resposta = self.enviar()
        self.assertEqual(resposta.status_code, 201, resposta.get_json())
        self.assertEqual(resposta.get_json()["uso"], {"mensagens_hoje": 5, "limite_diario": 30})


class ReservaTest(TesteComAlunoEAssunto):
    def test_reserva_so_passa_abaixo_do_limite(self):
        self.gastar(29)
        self.assertEqual(reservar_uso(self.id_usuario).usos, 30)
        with self.assertRaises(LimiteIAAtingido) as erro:
            reservar_uso(self.id_usuario)
        self.assertEqual(erro.exception.status, 429)
        self.assertEqual(uso_de_hoje(self.id_usuario), 30)

    def test_devolucao_volta_ao_dia_da_reserva_mesmo_depois_da_meia_noite(self):
        with relogio_brasilia(2026, 10, 13, 23, 59):
            reserva = reservar_uso(self.id_usuario)
        with relogio_brasilia(2026, 10, 14, 0, 1):
            reservar_uso(self.id_usuario)
            devolver_uso(reserva)
            self.assertEqual(uso_de_hoje(self.id_usuario), 1)
        usos = {u.data: u.total_requisicoes for u in UsoIA.query.all()}
        self.assertEqual(usos, {date(2026, 10, 13): 0, date(2026, 10, 14): 1})

    def test_devolucao_nunca_deixa_o_contador_negativo(self):
        reserva = reservar_uso(self.id_usuario)
        devolver_uso(reserva)
        devolver_uso(reserva)
        self.assertEqual(uso_de_hoje(self.id_usuario), 0)


class TetoGlobalDiarioTest(TesteComAlunoEAssunto):
    def test_desligado_por_padrao(self):
        self.assertIsNone(self.app.config["LIMITE_GLOBAL_DIARIO_IA"])

    def test_teto_do_servidor_soma_todos_os_alunos_e_responde_503(self):
        self.app.config["LIMITE_GLOBAL_DIARIO_IA"] = 5
        id_b, _ = self.criar_usuario_logado("bia@teste.com")
        self.gastar(2)
        self.gastar(3, id_usuario=id_b)

        with patch(FLASHCARDS) as ia:
            resposta = self.gerar_flashcards()
        self.assertEqual(resposta.status_code, 503)
        self.assertEqual(resposta.get_json(), {"erro": MENSAGEM_LIMITE_GLOBAL})
        ia.assert_not_called()
        self.assertEqual(uso_de_hoje(self.id_usuario), 2)


def _resposta_gemini(texto, tokens):
    resposta = MagicMock(status_code=200)
    resposta.json.return_value = {
        "candidates": [{"content": {"parts": [{"text": texto}]}}],
        "usageMetadata": {"totalTokenCount": tokens},
    }
    return resposta


class TokensTest(TesteComAlunoEAssunto):
    def test_tokens_da_geracao_sao_somados_ao_dia(self):
        cartoes = '[{"pergunta": "P", "resposta": "R"}]'
        with patch("app.services.gemini_service.requests.post", return_value=_resposta_gemini(cartoes, 123)):
            self.assertEqual(self.gerar_flashcards().status_code, 201)
            self.assertEqual(self.gerar_flashcards().status_code, 201)

        registro = UsoIA.query.filter_by(id_usuario=self.id_usuario).one()
        self.assertEqual((registro.total_requisicoes, registro.tokens_utilizados), (2, 246))


class ConfigComLimiteIA(TestConfig):
    RATELIMIT_ENABLED = True


class LimitesPorMinutoTest(TesteComAlunoEAssunto):
    """Pedidos inválidos (400) também contam na rajada: o teste não precisa da IA."""

    def setUp(self):
        self.app = create_app(ConfigComLimiteIA)
        self.contexto = self.app.app_context()
        self.contexto.push()
        db.create_all()
        self.cliente = self.app.test_client()
        limiter.reset()
        self.id_usuario, self.headers = self.criar_usuario_logado()
        self.id_materia, self.id_assunto = self.criar_materia_e_assunto(self.headers)

    def tearDown(self):
        limiter.reset()
        super().tearDown()

    def assertRajada(self, resposta, mensagem):
        self.assertEqual(resposta.status_code, 503)
        self.assertEqual(resposta.get_json(), {"erro": mensagem})

    def test_aluno_e_barrado_no_6o_pedido_do_minuto(self):
        for _ in range(5):
            self.assertEqual(self.gerar_flashcards(quantidade=0).status_code, 400)
        self.assertRajada(self.gerar_flashcards(quantidade=0), MENSAGEM_RAJADA_ALUNO)

    def test_as_rotas_de_ia_dividem_a_rajada_do_aluno(self):
        for _ in range(3):
            self.gerar_flashcards(quantidade=0)
        for _ in range(2):
            self.gerar_questionario(quantidade=0)
        self.assertRajada(self.gerar_flashcards(quantidade=0), MENSAGEM_RAJADA_ALUNO)

    def test_rajada_de_um_aluno_nao_barra_o_outro(self):
        for _ in range(6):
            self.gerar_flashcards(quantidade=0)
        _, headers_b = self.criar_usuario_logado("bia@teste.com")
        # 404: o assunto é da Ana, mas o importante é ter passado pelo limite.
        self.assertEqual(self.gerar_flashcards(headers=headers_b, quantidade=0).status_code, 404)

    def test_limite_global_soma_todos_os_alunos(self):
        self.app.config["LIMITE_IA_POR_MINUTO_GLOBAL"] = "3 per minute"
        _, headers_b = self.criar_usuario_logado("bia@teste.com")
        self.gerar_flashcards(quantidade=0)
        self.gerar_flashcards(headers=headers_b, quantidade=0)
        self.gerar_flashcards(quantidade=0)
        self.assertRajada(self.gerar_flashcards(headers=headers_b, quantidade=0), MENSAGEM_RAJADA_GLOBAL)

    def test_sem_token_continua_401(self):
        resposta = self.cliente.post(self.url("flashcards"), json={"quantidade": 1})
        self.assertEqual(resposta.status_code, 401)

    def test_rota_fora_da_ia_nao_entra_na_rajada(self):
        for _ in range(6):
            self.gerar_flashcards(quantidade=0)
        self.assertEqual(self.cliente.get("/materias", headers=self.headers).status_code, 200)
