"""
Testes da ofensiva (sequência) baseada na meta diária e do tempo de flashcards e
questões nas metas (US08, US09, US11, RN04).

Regra:
- com meta diária, o dia conta quando o tempo estudado chega à meta;
- sem meta diária, qualquer atividade conta (regra anterior às metas);
- flashcards e questões somam o tempo de resposta, menos os feitos dentro de uma sessão.

Calendário: 14/10/2026 é quarta. Horários em Brasília (relogio_brasilia).

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_ofensiva_meta -v
"""

from datetime import date, datetime, timedelta

from app.extensions import db
from app.models import (
    Flashcard,
    Notificacao,
    OrigemQuestionario,
    QuestaoQuestionario,
    Questionario,
    SequenciaEstudo,
    SessaoEstudo,
    StatusSessao,
)
from app.services.notificacao_service import job_sequencia_em_risco

from tests.base import TesteComBanco, relogio_brasilia


def utc(dia, hora, minuto=0):
    """Horário de Brasília em outubro/2026 → UTC sem fuso (como no banco)."""
    return datetime(2026, 10, dia, hora, minuto) + timedelta(hours=3)


class TesteOfensiva(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_usuario, self.headers = self.criar_usuario_logado()
        _, self.id_assunto = self.criar_materia_e_assunto(self.headers)

    def definir_meta(self, minutos):
        return self.cliente.put("/metas", json={"meta_diaria_minutos": minutos}, headers=self.headers)

    def revisar(self, segundos):
        card = Flashcard(id_assunto=self.id_assunto, pergunta="P?", resposta="R",
                         proxima_revisao=date(2026, 10, 1))
        db.session.add(card)
        db.session.commit()
        corpo = {"qualidade": 4}
        if segundos is not None:
            corpo["tempo_resposta_segundos"] = segundos
        resposta = self.cliente.post(f"/flashcards/{card.id}/revisar", json=corpo, headers=self.headers)
        self.assertEqual(resposta.status_code, 200, resposta.get_json())

    def responder_questionario(self, tempos):
        questionario = Questionario(id_assunto=self.id_assunto, origem=OrigemQuestionario.ia)
        db.session.add(questionario)
        db.session.flush()
        questoes = [
            QuestaoQuestionario(id_questionario=questionario.id, enunciado="Q", alternativas=["a", "b"],
                                alternativa_correta="a")
            for _ in tempos
        ]
        db.session.add_all(questoes)
        db.session.commit()
        respostas = [
            {"id_questao": q.id, "alternativa_selecionada": "a", "tempo_resposta_segundos": t}
            for q, t in zip(questoes, tempos)
        ]
        resposta = self.cliente.post(f"/questionarios/{questionario.id}/responder",
                                     json={"respostas": respostas}, headers=self.headers)
        self.assertEqual(resposta.status_code, 200, resposta.get_json())

    def sessao(self, iniciada_em, concluida_em=None, status=StatusSessao.concluida, minutos_previstos=60):
        sessao = SessaoEstudo(
            id_usuario=self.id_usuario, titulo="Estudo", id_assunto=self.id_assunto,
            inicio_previsto=iniciada_em, fim_previsto=iniciada_em + timedelta(minutes=minutos_previstos),
            status=status, iniciada_em=iniciada_em, concluida_em=concluida_em,
        )
        db.session.add(sessao)
        db.session.commit()
        return sessao.id

    def sequencia(self):
        return self.cliente.get("/sequencia", headers=self.headers).get_json()

    def minutos_hoje(self):
        return self.cliente.get("/metas", headers=self.headers).get_json()["diaria"]["minutos_estudados"]


class SemMetaDiariaTest(TesteOfensiva):
    def test_qualquer_atividade_conta_o_dia(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            self.revisar(None)  # nem precisa de tempo
            sequencia = self.sequencia()
        self.assertEqual(sequencia["regra"], "atividade")
        self.assertTrue(sequencia["estudou_hoje"])
        self.assertEqual(sequencia["sequencia_atual"], 1)


class ComMetaDiariaTest(TesteOfensiva):
    def setUp(self):
        super().setUp()
        self.definir_meta(10)

    def test_dia_so_conta_quando_o_tempo_chega_a_meta(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            self.revisar(300)
            self.assertEqual(self.sequencia()["regra"], "meta_diaria")
            self.assertFalse(self.sequencia()["estudou_hoje"])
            self.revisar(300)
            sequencia = self.sequencia()
        self.assertTrue(sequencia["estudou_hoje"])
        self.assertEqual(sequencia["sequencia_atual"], 1)

    def test_questoes_somam_o_tempo_de_cada_resposta(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            self.responder_questionario([200, 200, None])
            self.assertEqual(self.minutos_hoje(), 6)
            self.assertFalse(self.sequencia()["estudou_hoje"])
            self.responder_questionario([240])
            self.assertTrue(self.sequencia()["estudou_hoje"])

    def test_resposta_sem_tempo_nao_soma(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            for _ in range(3):
                self.revisar(None)
            self.assertEqual(self.minutos_hoje(), 0)
            self.assertFalse(self.sequencia()["estudou_hoje"])

    def test_sessao_concluida_que_bate_a_meta_conta_o_dia(self):
        id_sessao = self.sessao(utc(14, 9, 0), status=StatusSessao.em_andamento)
        with relogio_brasilia(2026, 10, 14, 9, 15):
            self.cliente.post(f"/sessoes/{id_sessao}/concluir", headers=self.headers)
            self.assertTrue(self.sequencia()["estudou_hoje"])

    def test_flashcard_dentro_de_sessao_nao_soma_em_dobro(self):
        self.sessao(utc(14, 9, 0), concluida_em=utc(14, 9, 5))
        with relogio_brasilia(2026, 10, 14, 9, 3):
            self.revisar(120)  # durante a sessão: o cronômetro já contou
        with relogio_brasilia(2026, 10, 14, 10, 0):
            self.assertEqual(self.minutos_hoje(), 5)

    def test_sessao_em_andamento_segura_o_tempo_e_cancelar_devolve(self):
        id_sessao = self.sessao(utc(14, 9, 0), status=StatusSessao.em_andamento)
        with relogio_brasilia(2026, 10, 14, 9, 30):
            self.revisar(600)
            self.assertEqual(self.minutos_hoje(), 0)
            self.assertFalse(self.sequencia()["estudou_hoje"])
            # Cancelada, a sessão não conta; o flashcard volta a somar e bate a meta.
            self.cliente.post(f"/sessoes/{id_sessao}/cancelar", headers=self.headers)
            self.assertEqual(self.minutos_hoje(), 10)
            self.assertTrue(self.sequencia()["estudou_hoje"])

    def test_baixar_a_meta_abaixo_do_estudado_conta_o_dia_e_subir_nao_desconta(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            self.revisar(300)
            self.assertFalse(self.sequencia()["estudou_hoje"])
            self.definir_meta(5)
            self.assertTrue(self.sequencia()["estudou_hoje"])
            self.definir_meta(60)
            self.assertTrue(self.sequencia()["estudou_hoje"])

    def test_remover_a_meta_volta_a_regra_de_atividade(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            self.cliente.put("/metas", json={"meta_diaria_minutos": None}, headers=self.headers)
            self.assertEqual(self.sequencia()["regra"], "atividade")
            self.revisar(None)
            self.assertTrue(self.sequencia()["estudou_hoje"])

    def test_sequencia_continua_nos_dias_em_que_bateu_a_meta(self):
        for dia in (13, 14):
            with relogio_brasilia(2026, 10, dia, 10, 0):
                self.revisar(600)
        with relogio_brasilia(2026, 10, 14, 11, 0):
            self.assertEqual(self.sequencia()["sequencia_atual"], 2)

    def test_dia_sem_bater_a_meta_quebra_a_sequencia(self):
        with relogio_brasilia(2026, 10, 13, 10, 0):
            self.revisar(600)
        with relogio_brasilia(2026, 10, 14, 10, 0):
            self.revisar(60)  # estudou, mas não bateu a meta
        with relogio_brasilia(2026, 10, 15, 10, 0):
            self.assertEqual(self.sequencia()["sequencia_atual"], 0)


class AvisoDaNoiteComMetaTest(TesteOfensiva):
    def test_sessao_em_andamento_recebe_texto_da_meta_e_nao_o_de_flashcard(self):
        self.definir_meta(30)
        db.session.add(SequenciaEstudo(id_usuario=self.id_usuario, sequencia_atual=4, maior_sequencia=4,
                                       ultimo_dia_estudado=date(2026, 10, 13)))
        db.session.commit()
        self.sessao(utc(14, 19, 30), status=StatusSessao.em_andamento, minutos_previstos=120)

        job_sequencia_em_risco(datetime(2026, 10, 14, 20, 0))

        aviso = Notificacao.query.filter_by(tipo="sequencia_em_risco").one()
        self.assertIn("meta", aviso.corpo)
        self.assertNotIn("flashcard", aviso.corpo)
