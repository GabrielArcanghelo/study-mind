"""
Testes de POST /questionarios/<id>/responder: respostas repetidas, de outro
questionário ou malformadas dão 400 sem gravar tentativa; respostas válidas
continuam corrigidas como antes.

O Gemini é simulado: a geração devolve sempre as mesmas 3 questões.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_responder_questionario -v
"""

from unittest.mock import patch

from app.models import TentativaQuestionario

from tests.base import TesteComBanco

QUESTOES_FIXAS = [
    {"enunciado": f"Pergunta {n}?", "alternativas": ["A", "B", "C", "D"],
     "alternativa_correta": "A", "explicacao": f"Explicação {n}"}
    for n in range(1, 4)
]


class ResponderQuestionarioTest(TesteComBanco):
    def setUp(self):
        super().setUp()
        _, self.headers = self.criar_usuario_logado()
        self.id_materia, self.id_assunto = self.criar_materia_e_assunto(self.headers)
        self.id, self.ids_questoes = self.gerar_questionario()

    def gerar_questionario(self):
        url = f"/materias/{self.id_materia}/assuntos/{self.id_assunto}/questionarios/gerar"
        with patch("app.routes.questionarios.gerar_questionario", return_value=QUESTOES_FIXAS):
            corpo = self.cliente.post(url, json={"quantidade": 3}, headers=self.headers).get_json()
        return corpo["id"], [q["id"] for q in corpo["questoes"]]

    def responder(self, respostas, headers=None):
        return self.cliente.post(
            f"/questionarios/{self.id}/responder",
            json={"respostas": respostas}, headers=headers or self.headers,
        )

    def assertRecusado(self, resposta, trecho):
        self.assertEqual(resposta.status_code, 400, resposta.get_data(as_text=True))
        self.assertEqual(list(resposta.get_json()), ["erro"])
        self.assertIn(trecho, resposta.get_json()["erro"])
        self.assertEqual(TentativaQuestionario.query.count(), 0)

    # --- Recusas -------------------------------------------------------------

    def test_questao_repetida_da_400(self):
        q1 = self.ids_questoes[0]
        resposta = self.responder([
            {"id_questao": q1, "alternativa_selecionada": "A"},
            {"id_questao": q1, "alternativa_selecionada": "A"},
        ])
        self.assertRecusado(resposta, "mais de uma vez")

    def test_questao_de_outro_questionario_da_400(self):
        _, ids_outro = self.gerar_questionario()
        resposta = self.responder([{"id_questao": ids_outro[0], "alternativa_selecionada": "A"}])
        self.assertRecusado(resposta, "não pertence")

    def test_questao_inexistente_ou_id_invalido_da_400(self):
        # 1.0 e True valem 1 como chave de dicionário; a questão 1 existe aqui.
        self.assertIn(1, self.ids_questoes)
        for id_questao in [9999, "1", None, 1.0, True]:
            with self.subTest(id_questao=id_questao):
                resposta = self.responder([{"id_questao": id_questao, "alternativa_selecionada": "A"}])
                self.assertRecusado(resposta, "não pertence")

    def test_item_que_nao_e_objeto_da_400_e_nao_500(self):
        for item in [5, "texto", [1], None]:
            with self.subTest(item=item):
                self.assertRecusado(self.responder([item]), "deve ser um objeto")

    def test_um_item_invalido_recusa_a_lista_inteira(self):
        q1, q2, _ = self.ids_questoes
        resposta = self.responder([
            {"id_questao": q1, "alternativa_selecionada": "A"},
            {"id_questao": q2, "alternativa_selecionada": "A"},
            {"id_questao": q1, "alternativa_selecionada": "B"},
        ])
        self.assertRecusado(resposta, "mais de uma vez")

    # --- Comportamento válido preservado -------------------------------------

    def test_todas_certas_da_100(self):
        resposta = self.responder([{"id_questao": q, "alternativa_selecionada": "A"} for q in self.ids_questoes])
        self.assertEqual(resposta.status_code, 200)
        corpo = resposta.get_json()
        self.assertEqual((corpo["pontuacao"], corpo["acertos"], corpo["total_questoes"]), (100.0, 3, 3))
        self.assertEqual(len(corpo["detalhes"]), 3)

    def test_parcial_e_nula_contam_sobre_o_total(self):
        q1, q2, _ = self.ids_questoes
        resposta = self.responder([
            {"id_questao": q1, "alternativa_selecionada": "A"},
            {"id_questao": q2, "alternativa_selecionada": None},
        ])
        self.assertEqual(resposta.status_code, 200)
        corpo = resposta.get_json()
        self.assertEqual((corpo["acertos"], corpo["pontuacao"]), (1, 33.33))
        self.assertEqual([d["id_questao"] for d in corpo["detalhes"]], [q1, q2])
        self.assertEqual(corpo["detalhes"][1]["alternativa_correta"], "A")

    def test_pode_refazer_e_cada_envio_cria_uma_tentativa(self):
        respostas = [{"id_questao": q, "alternativa_selecionada": "B"} for q in self.ids_questoes]
        self.assertEqual(self.responder(respostas).status_code, 200)
        self.assertEqual(self.responder(respostas).status_code, 200)
        self.assertEqual(TentativaQuestionario.query.count(), 2)

    def test_questionario_de_outro_usuario_continua_404(self):
        _, headers_bia = self.criar_usuario_logado("bia@teste.com")
        resposta = self.responder(
            [{"id_questao": self.ids_questoes[0], "alternativa_selecionada": "A"}], headers=headers_bia,
        )
        self.assertEqual(resposta.status_code, 404)
