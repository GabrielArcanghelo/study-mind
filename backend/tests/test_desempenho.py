"""
Testes do Bloco 16: desempenho × tempo de resposta, com relógio simulado.

Calendário usado: "hoje" é quarta, 28/10/2026 (12h em Brasília). As semanas
começam na segunda: 26/10 é a semana atual, 19/10 a anterior, e assim por
diante. As respostas são inseridas direto no banco (como em test_metas.py),
com horários escritos em Brasília e convertidos para UTC.
"""

import unittest
from datetime import date, datetime, timedelta

from app.extensions import db
from app.models import (
    Flashcard, OrigemQuestionario, QuestaoQuestionario, Questionario,
    RespostaQuestionario, RevisaoFlashcard, TentativaQuestionario,
)

from tests.base import TesteComBanco, relogio_brasilia


def utc(mes, dia, hora=12, minuto=0):
    """Horário de Brasília em 2026 → UTC sem fuso (como no banco)."""
    return datetime(2026, mes, dia, hora, minuto) + timedelta(hours=3)


QUARTA = utc(10, 28, 10)  # um instante qualquer da semana atual


class TesteDesempenho(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_usuario, self.headers = self.criar_usuario_logado()
        self.id_materia, self.id_assunto = self.criar_materia_e_assunto(self.headers)

    def questao(self, quando, tempo, correta=True, dificuldade="medio", id_assunto=None, id_usuario=None):
        """Uma resposta de questão, numa tentativa concluída em `quando` (UTC)."""
        questionario = Questionario(
            id_assunto=id_assunto or self.id_assunto, origem=OrigemQuestionario.ia, dificuldade=dificuldade,
        )
        db.session.add(questionario)
        db.session.flush()
        questao = QuestaoQuestionario(
            id_questionario=questionario.id, enunciado="?", alternativas=["a", "b"], alternativa_correta="a",
        )
        tentativa = TentativaQuestionario(
            id_questionario=questionario.id, id_usuario=id_usuario or self.id_usuario,
            pontuacao=0, concluido_em=quando,
        )
        db.session.add_all([questao, tentativa])
        db.session.flush()
        db.session.add(RespostaQuestionario(
            id_tentativa=tentativa.id, id_questao=questao.id, alternativa_selecionada="a",
            correta=correta, tempo_resposta_segundos=tempo,
        ))
        db.session.commit()

    def revisao(self, quando, tempo, qualidade=4, dificuldade="medio", id_assunto=None):
        """Uma revisão de flashcard feita em `quando` (UTC)."""
        flashcard = Flashcard(
            id_assunto=id_assunto or self.id_assunto, pergunta="?", resposta="!",
            proxima_revisao=date(2026, 10, 1), dificuldade=dificuldade,
        )
        db.session.add(flashcard)
        db.session.flush()
        db.session.add(RevisaoFlashcard(
            id_flashcard=flashcard.id, revisado_em=quando, qualidade=qualidade, tempo_resposta_segundos=tempo,
        ))
        db.session.commit()

    def resposta(self, headers=None, **parametros):
        with relogio_brasilia(2026, 10, 28, 12, 0):
            return self.cliente.get("/desempenho", query_string=parametros, headers=headers or self.headers)

    def desempenho(self, **parametros):
        resposta = self.resposta(**parametros)
        self.assertEqual(resposta.status_code, 200, resposta.get_json())
        return resposta.get_json()

    @staticmethod
    def faixa(corpo, codigo):
        return next(f for f in corpo["faixas"] if f["faixa"] == codigo)

    @staticmethod
    def semana(corpo, inicio):
        return next(s for s in corpo["semanas"] if s["inicio"] == inicio)


class EstruturaTest(TesteDesempenho):
    def test_sem_respostas_traz_todas_as_semanas_e_faixas_zeradas(self):
        corpo = self.desempenho()
        self.assertEqual(corpo["filtros"], {"semanas": 8, "materia": None, "tipo": None, "dificuldade": None})
        self.assertEqual(corpo["periodo"], {"inicio": "2026-09-07", "fim": "2026-10-28"})
        self.assertEqual(corpo["minimo_respostas"], 5)
        self.assertEqual(corpo["total_respostas"], 0)
        self.assertEqual(corpo["excluidas_sem_tempo"], 0)
        self.assertEqual(len(corpo["semanas"]), 8)
        self.assertEqual(corpo["semanas"][0]["inicio"], "2026-09-07")
        self.assertEqual(corpo["semanas"][-1]["inicio"], "2026-10-26")
        self.assertEqual([f["faixa"] for f in corpo["faixas"]], ["ate_10", "10_a_30", "30_a_60", "mais_de_60"])
        for item in corpo["faixas"] + corpo["semanas"] + [corpo["geral"]]:
            self.assertEqual(item["total"], 0)
            self.assertIsNone(item["taxa_acerto"])
            self.assertTrue(item["poucos_dados"])

    def test_sem_token_responde_401(self):
        resposta = self.cliente.get("/desempenho")
        self.assertEqual(resposta.status_code, 401)
        self.assertIn("erro", resposta.get_json())


class FaixasTest(TesteDesempenho):
    def test_limites_ficam_na_faixa_de_baixo(self):
        for tempo in (0, 10, 11, 30, 31, 60, 61, 600):
            self.questao(QUARTA, tempo)
        corpo = self.desempenho()
        self.assertEqual([f["total"] for f in corpo["faixas"]], [2, 2, 2, 2])
        self.assertEqual(
            [(f["segundos_min"], f["segundos_max"]) for f in corpo["faixas"]],
            [(0, 10), (11, 30), (31, 60), (61, None)],
        )

    def test_taxa_de_acerto_por_faixa(self):
        for correta in (True, True, True, True, False):
            self.questao(QUARTA, 5, correta=correta)
        faixa = self.faixa(self.desempenho(), "ate_10")
        self.assertEqual((faixa["total"], faixa["acertos"], faixa["taxa_acerto"]), (5, 4, 80.0))
        self.assertFalse(faixa["poucos_dados"])

    def test_flashcard_acerta_com_qualidade_3_ou_mais(self):
        for qualidade in (0, 2, 3, 4, 5):
            self.revisao(QUARTA, 20, qualidade=qualidade)
        faixa = self.faixa(self.desempenho(), "10_a_30")
        self.assertEqual((faixa["acertos"], faixa["taxa_acerto"]), (3, 60.0))


class PoucosDadosTest(TesteDesempenho):
    def test_quatro_respostas_sao_poucos_dados(self):
        for _ in range(4):
            self.questao(QUARTA, 5)
        corpo = self.desempenho()
        faixa, semana = self.faixa(corpo, "ate_10"), self.semana(corpo, "2026-10-26")
        for item in (faixa, semana, corpo["geral"]):
            self.assertEqual((item["total"], item["acertos"]), (4, 4))  # o total continua aparecendo
            self.assertIsNone(item["taxa_acerto"])
            self.assertTrue(item["poucos_dados"])
        self.assertIsNone(semana["mediana_segundos"])

    def test_cinco_respostas_ja_tem_valor(self):
        for _ in range(5):
            self.questao(QUARTA, 5)
        semana = self.semana(self.desempenho(), "2026-10-26")
        self.assertEqual((semana["taxa_acerto"], semana["mediana_segundos"]), (100.0, 5))
        self.assertFalse(semana["poucos_dados"])


class MedianaTest(TesteDesempenho):
    def test_quantidade_impar_usa_o_valor_do_meio(self):
        for tempo in (5, 7, 100, 8, 9):  # média seria 25,8
            self.questao(QUARTA, tempo)
        self.assertEqual(self.semana(self.desempenho(), "2026-10-26")["mediana_segundos"], 8)

    def test_quantidade_par_usa_a_media_dos_dois_do_meio(self):
        for tempo in (4, 6, 8, 10, 12, 100):  # média seria 23,3
            self.revisao(QUARTA, tempo)
        corpo = self.desempenho()
        self.assertEqual(self.semana(corpo, "2026-10-26")["mediana_segundos"], 9)
        self.assertEqual(corpo["geral"]["mediana_segundos"], 9)


class SemanasTest(TesteDesempenho):
    def test_virada_da_semana_segue_o_dia_do_aluno(self):
        # Em UTC os dois instantes caem no mesmo dia (26/10, 02h59 e 03h00).
        self.questao(utc(10, 25, 23, 59), 5)  # domingo 23h59 em Brasília
        self.questao(utc(10, 26, 0, 0), 5)    # segunda 00h00 em Brasília
        corpo = self.desempenho()
        self.assertEqual(self.semana(corpo, "2026-10-19")["total"], 1)
        self.assertEqual(self.semana(corpo, "2026-10-26")["total"], 1)

    def test_periodo_de_4_semanas_corta_o_que_veio_antes(self):
        self.questao(utc(10, 4, 23, 59), 5)  # domingo antes da 1ª semana: fora
        self.questao(utc(10, 5, 0, 0), 5)    # segunda 05/10: 1ª semana
        self.questao(QUARTA, 5)              # semana atual (incompleta) entra
        corpo = self.desempenho(semanas=4)
        self.assertEqual(corpo["periodo"]["inicio"], "2026-10-05")
        self.assertEqual([s["inicio"] for s in corpo["semanas"]],
                         ["2026-10-05", "2026-10-12", "2026-10-19", "2026-10-26"])
        self.assertEqual([s["total"] for s in corpo["semanas"]], [1, 0, 0, 1])
        self.assertEqual(corpo["total_respostas"], 2)

    def test_12_semanas(self):
        self.questao(utc(8, 9, 23, 59), 5)  # domingo 09/08: fora
        self.questao(utc(8, 10), 5)         # segunda 10/08 = 1ª semana de 12
        corpo = self.desempenho(semanas=12)
        self.assertEqual(len(corpo["semanas"]), 12)
        self.assertEqual(corpo["semanas"][0]["inicio"], "2026-08-10")
        self.assertEqual(corpo["semanas"][0]["total"], 1)


class FiltrosTest(TesteDesempenho):
    def setUp(self):
        super().setUp()
        id_fisica = self.cliente.post("/materias", json={"nome": "Física"}, headers=self.headers).get_json()["id"]
        self.id_fisica = id_fisica
        self.id_assunto_fisica = self.cliente.post(
            f"/materias/{id_fisica}/assuntos", json={"nome": "Óptica"}, headers=self.headers
        ).get_json()["id"]

    def test_materia_tipo_e_dificuldade_combinados(self):
        self.questao(QUARTA, 5, dificuldade="dificil")                                        # entra
        self.questao(QUARTA, 5, dificuldade="dificil")                                        # entra
        self.questao(QUARTA, 5, dificuldade="facil")                                          # outra dificuldade
        self.questao(QUARTA, 5, dificuldade="dificil", id_assunto=self.id_assunto_fisica)     # outra matéria
        self.revisao(QUARTA, 5, dificuldade="dificil")                                        # outro tipo
        corpo = self.desempenho(materia=self.id_materia, tipo="questoes", dificuldade="dificil")
        self.assertEqual(corpo["total_respostas"], 2)
        self.assertEqual(corpo["filtros"], {
            "semanas": 8, "materia": self.id_materia, "tipo": "questoes", "dificuldade": "dificil",
        })

    def test_dificuldade_nao_informada_pega_os_registros_antigos(self):
        self.questao(QUARTA, 5, dificuldade=None)
        self.revisao(QUARTA, 5, dificuldade=None)
        self.revisao(QUARTA, 5, dificuldade="medio")
        self.assertEqual(self.desempenho(dificuldade="nao_informada")["total_respostas"], 2)
        self.assertEqual(self.desempenho(dificuldade="nao_informada", tipo="flashcards")["total_respostas"], 1)

    def test_sem_tipo_soma_questoes_e_flashcards(self):
        self.questao(QUARTA, 5)
        self.revisao(QUARTA, 5, id_assunto=self.id_assunto_fisica)
        self.assertEqual(self.desempenho()["total_respostas"], 2)
        self.assertEqual(self.desempenho(tipo="flashcards")["total_respostas"], 1)
        self.assertEqual(self.desempenho(materia=self.id_fisica)["total_respostas"], 1)

    def test_parametros_invalidos_respondem_400(self):
        for parametros in ({"semanas": 5}, {"semanas": "oito"}, {"tipo": "anotacoes"},
                           {"dificuldade": "Facil"}, {"materia": "abc"}, {"materia": "-1"}):
            with self.subTest(parametros=parametros):
                resposta = self.resposta(**parametros)
                self.assertEqual(resposta.status_code, 400)
                self.assertIn("erro", resposta.get_json())

    def test_materia_de_outro_aluno_responde_404(self):
        _, headers_outro = self.criar_usuario_logado("bia@teste.com")
        id_outra = self.cliente.post("/materias", json={"nome": "Química"}, headers=headers_outro).get_json()["id"]
        resposta = self.resposta(materia=id_outra)
        self.assertEqual(resposta.status_code, 404)
        self.assertEqual(resposta.get_json(), {"erro": "Matéria não encontrada."})


class ExclusaoEIsolamentoTest(TesteDesempenho):
    def test_respostas_sem_tempo_ficam_de_fora_e_sao_contadas(self):
        self.questao(QUARTA, None, correta=False)
        self.revisao(QUARTA, None, qualidade=0)
        for _ in range(5):
            self.questao(QUARTA, 5)
        corpo = self.desempenho()
        self.assertEqual(corpo["total_respostas"], 5)
        self.assertEqual(corpo["excluidas_sem_tempo"], 2)
        self.assertEqual(corpo["geral"]["taxa_acerto"], 100.0)  # as erradas sem tempo não pesam
        # A contagem de excluídas respeita os filtros.
        self.assertEqual(self.desempenho(tipo="flashcards")["excluidas_sem_tempo"], 1)

    def test_respostas_de_outro_aluno_nao_aparecem(self):
        id_outro, headers_outro = self.criar_usuario_logado("bia@teste.com")
        _, id_assunto_outro = self.criar_materia_e_assunto(headers_outro)
        self.questao(QUARTA, 5, id_assunto=id_assunto_outro, id_usuario=id_outro)
        self.revisao(QUARTA, 5, id_assunto=id_assunto_outro)
        self.assertEqual(self.desempenho()["total_respostas"], 0)
        self.assertEqual(self.desempenho(headers=headers_outro)["total_respostas"], 2)


class CapturaFlashcardTest(TesteDesempenho):
    def setUp(self):
        super().setUp()
        flashcard = Flashcard(id_assunto=self.id_assunto, pergunta="?", resposta="!",
                              proxima_revisao=date(2026, 10, 1))
        db.session.add(flashcard)
        db.session.commit()
        self.id_flashcard = flashcard.id

    def revisar(self, corpo):
        with relogio_brasilia(2026, 10, 28, 12, 0):
            return self.cliente.post(f"/flashcards/{self.id_flashcard}/revisar", json=corpo, headers=self.headers)

    def test_tempo_invalido_responde_400_sem_gravar(self):
        for tempo in (-1, 601, "5", True, 2.5):
            with self.subTest(tempo=tempo):
                resposta = self.revisar({"qualidade": 4, "tempo_resposta_segundos": tempo})
                self.assertEqual(resposta.status_code, 400)
                self.assertIn("tempo_resposta_segundos", resposta.get_json()["erro"])
        self.assertEqual(RevisaoFlashcard.query.count(), 0)
        self.assertEqual(db.session.get(Flashcard, self.id_flashcard).repeticoes, 0)  # SM-2 não rodou

    def test_grava_tempo_e_horario_do_relogio(self):
        for tempo in (0, 600, None):
            self.assertEqual(self.revisar({"qualidade": 4, "tempo_resposta_segundos": tempo}).status_code, 200)
        revisoes = RevisaoFlashcard.query.order_by(RevisaoFlashcard.id).all()
        self.assertEqual([r.tempo_resposta_segundos for r in revisoes], [0, 600, None])
        self.assertEqual(revisoes[0].revisado_em, utc(10, 28, 12))


class CapturaQuestaoTest(TesteDesempenho):
    def setUp(self):
        super().setUp()
        questionario = Questionario(id_assunto=self.id_assunto, origem=OrigemQuestionario.ia)
        db.session.add(questionario)
        db.session.flush()
        self.questoes = [
            QuestaoQuestionario(id_questionario=questionario.id, enunciado=f"Q{n}",
                                alternativas=["a", "b"], alternativa_correta="a")
            for n in (1, 2)
        ]
        db.session.add_all(self.questoes)
        db.session.commit()
        self.id_questionario = questionario.id

    def responder(self, respostas):
        with relogio_brasilia(2026, 10, 28, 12, 0):
            return self.cliente.post(f"/questionarios/{self.id_questionario}/responder",
                                     json={"respostas": respostas}, headers=self.headers)

    def test_grava_o_tempo_de_cada_resposta(self):
        q1, q2 = (q.id for q in self.questoes)
        resposta = self.responder([
            {"id_questao": q1, "alternativa_selecionada": "a", "tempo_resposta_segundos": 15},
            {"id_questao": q2, "alternativa_selecionada": "b"},  # sem tempo: grava NULL
        ])
        self.assertEqual(resposta.status_code, 200)
        tempos = {r.id_questao: r.tempo_resposta_segundos for r in RespostaQuestionario.query.all()}
        self.assertEqual(tempos, {q1: 15, q2: None})
        self.assertEqual(TentativaQuestionario.query.one().concluido_em, utc(10, 28, 12))

    def test_tempo_invalido_responde_400_sem_gravar(self):
        q1, q2 = (q.id for q in self.questoes)
        resposta = self.responder([
            {"id_questao": q1, "alternativa_selecionada": "a", "tempo_resposta_segundos": 15},
            {"id_questao": q2, "alternativa_selecionada": "a", "tempo_resposta_segundos": 601},
        ])
        self.assertEqual(resposta.status_code, 400)
        self.assertIn(f"Questão {q2}", resposta.get_json()["erro"])
        self.assertEqual(TentativaQuestionario.query.count(), 0)


if __name__ == "__main__":
    unittest.main()
