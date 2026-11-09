"""
Testes do "Estudar agora" (US06, RNF02, RN03, RN01):
  - a sessão imediata nasce em andamento, ligada a um assunto do aluno;
  - só uma sessão em andamento por vez, agendada ou imediata;
  - o tempo registrado fica limitado ao teto de 4 h;
  - conta na sequência e nas metas como qualquer sessão concluída;
  - não ocupa a agenda nem gera lembrete, atraso ou "perdida".
"""

import unittest
from datetime import date, datetime, timedelta

from app.extensions import db
from app.models import Notificacao, SequenciaEstudo, SessaoEstudo, StatusSessao
from app.services.notificacao_service import job_lembretes_sessao, job_sessoes_atrasadas_e_perdidas

from tests.base import TesteComBanco, relogio_brasilia, termina_em_z

QUATRO_HORAS = 4 * 3600


class EstudarAgoraTest(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_usuario, self.headers = self.criar_usuario_logado()
        _, self.id_assunto = self.criar_materia_e_assunto(self.headers)

    def estudar_agora(self, corpo=None):
        if corpo is None:
            corpo = {"id_assunto": self.id_assunto}
        return self.cliente.post("/sessoes/estudar-agora", json=corpo, headers=self.headers)

    def contexto_do_botao(self):
        resposta = self.cliente.get("/sessoes/estudar-agora", headers=self.headers)
        self.assertEqual(resposta.status_code, 200, resposta.get_json())
        return resposta.get_json()

    def post(self, id_sessao, acao):
        return self.cliente.post(f"/sessoes/{id_sessao}/{acao}", headers=self.headers)

    def inserir_sessao(self, inicio, duracao, status, iniciada_em=None, imediata=False, id_assunto=None):
        sessao = SessaoEstudo(
            id_usuario=self.id_usuario,
            id_assunto=id_assunto,
            titulo="Sessão de teste",
            inicio_previsto=inicio,
            fim_previsto=inicio + duracao,
            status=status,
            iniciada_em=iniciada_em,
            imediata=imediata,
        )
        db.session.add(sessao)
        db.session.commit()
        return sessao.id

    # --- Criação ---------------------------------------------------------------

    def test_cria_sessao_imediata_ja_em_andamento(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            resposta = self.estudar_agora()

        self.assertEqual(resposta.status_code, 201, resposta.get_json())
        corpo = resposta.get_json()
        self.assertEqual(corpo["status"], "em_andamento")
        self.assertTrue(corpo["imediata"])
        self.assertEqual(corpo["id_assunto"], self.id_assunto)
        self.assertEqual(corpo["titulo"], "Matemática: Frações")
        self.assertEqual(corpo["tipo_sessao"], "livre")
        # 10h em Brasília = 13h UTC; o fim previsto é o teto de 4 h.
        self.assertEqual(corpo["iniciada_em"], "2026-10-14T13:00:00Z")
        self.assertEqual(corpo["inicio_previsto"], "2026-10-14T13:00:00Z")
        self.assertEqual(corpo["fim_previsto"], "2026-10-14T17:00:00Z")
        self.assertEqual(corpo["duracao_segundos"], QUATRO_HORAS)
        for campo in ("inicio_previsto", "fim_previsto", "iniciada_em"):
            self.assertTrue(termina_em_z(corpo[campo]), campo)

    def test_sessao_agendada_continua_com_imediata_falso(self):
        inicio = datetime.utcnow() + timedelta(hours=1)
        resposta = self.cliente.post("/sessoes", json={
            "titulo": "Revisar",
            "id_assunto": self.id_assunto,
            "inicio_previsto": inicio.isoformat() + "Z",
            "fim_previsto": (inicio + timedelta(hours=1)).isoformat() + "Z",
        }, headers=self.headers)

        self.assertEqual(resposta.status_code, 201, resposta.get_json())
        self.assertFalse(resposta.get_json()["imediata"])

    def test_sem_assunto_e_recusado(self):
        for corpo in ({}, {"id_assunto": None}, {"id_assunto": "1"}, {"id_assunto": True}):
            with self.subTest(corpo=corpo):
                resposta = self.estudar_agora(corpo)
                self.assertEqual(resposta.status_code, 400)
                self.assertEqual(resposta.get_json()["erro"], "Escolha um assunto para estudar.")
        self.assertEqual(SessaoEstudo.query.count(), 0)

    def test_assunto_de_outro_aluno_e_recusado(self):
        _, headers_outro = self.criar_usuario_logado("bia@teste.com")
        _, id_assunto_outro = self.criar_materia_e_assunto(headers_outro)

        resposta = self.estudar_agora({"id_assunto": id_assunto_outro})

        self.assertEqual(resposta.status_code, 400)
        self.assertEqual(resposta.get_json()["erro"], "Assunto não encontrado.")

    # --- Uma sessão em andamento por vez ---------------------------------------

    def test_com_agendada_em_andamento_e_recusado(self):
        agora = datetime.utcnow()
        id_agendada = self.inserir_sessao(
            agora, timedelta(hours=1), StatusSessao.em_andamento, iniciada_em=agora,
        )

        resposta = self.estudar_agora()

        self.assertEqual(resposta.status_code, 409)
        self.assertEqual(resposta.get_json(), {
            "erro": "Já existe uma sessão em andamento.",
            "id_sessao_em_andamento": id_agendada,
        })

    def test_com_imediata_em_andamento_outra_imediata_e_recusada(self):
        id_imediata = self.estudar_agora().get_json()["id"]

        resposta = self.estudar_agora()

        self.assertEqual(resposta.status_code, 409)
        self.assertEqual(resposta.get_json()["id_sessao_em_andamento"], id_imediata)

    def test_com_imediata_em_andamento_iniciar_agendada_e_recusado(self):
        id_imediata = self.estudar_agora().get_json()["id"]
        id_agendada = self.inserir_sessao(datetime.utcnow(), timedelta(hours=1), StatusSessao.pendente)

        resposta = self.post(id_agendada, "iniciar")

        self.assertEqual(resposta.status_code, 409)
        self.assertEqual(resposta.get_json()["id_sessao_em_andamento"], id_imediata)

    def test_imediata_nao_ocupa_a_agenda(self):
        self.estudar_agora()
        inicio = datetime.utcnow() + timedelta(hours=1)

        resposta = self.cliente.post("/sessoes", json={
            "titulo": "Revisar frações",
            "id_assunto": self.id_assunto,
            "inicio_previsto": inicio.isoformat() + "Z",
            "fim_previsto": (inicio + timedelta(hours=1)).isoformat() + "Z",
        }, headers=self.headers)

        self.assertEqual(resposta.status_code, 201, resposta.get_json())

    # --- Teto de 4 h e conclusão ------------------------------------------------

    def test_concluir_depois_do_teto_registra_4_horas(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            id_sessao = self.estudar_agora().get_json()["id"]
        with relogio_brasilia(2026, 10, 14, 15, 0):
            resposta = self.post(id_sessao, "concluir")

        self.assertEqual(resposta.status_code, 200, resposta.get_json())
        corpo = resposta.get_json()
        self.assertEqual(corpo["tempo_estudado_segundos"], QUATRO_HORAS)
        self.assertEqual(corpo["concluida_em"], "2026-10-14T17:00:00Z")

    def test_concluir_antes_do_teto_registra_o_tempo_real(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            id_sessao = self.estudar_agora().get_json()["id"]
        with relogio_brasilia(2026, 10, 14, 10, 20):
            resposta = self.post(id_sessao, "concluir")

        self.assertEqual(resposta.get_json()["tempo_estudado_segundos"], 20 * 60)

    def test_descartar_nao_registra_tempo_nem_sequencia(self):
        with relogio_brasilia(2026, 10, 14, 10, 0):
            id_sessao = self.estudar_agora().get_json()["id"]
        with relogio_brasilia(2026, 10, 16, 9, 0):
            resposta = self.post(id_sessao, "cancelar")

        self.assertEqual(resposta.status_code, 200, resposta.get_json())
        self.assertEqual(resposta.get_json()["status"], "cancelada")
        self.assertIsNone(resposta.get_json()["concluida_em"])
        self.assertIsNone(SequenciaEstudo.query.filter_by(id_usuario=self.id_usuario).first())

    def test_concluida_conta_na_sequencia_e_nas_metas(self):
        # 45 min estudados batem a meta diária de 45: o dia conta na sequência.
        self.cliente.put("/metas", json={"meta_diaria_minutos": 45, "meta_semanal_minutos": 60}, headers=self.headers)
        with relogio_brasilia(2026, 10, 14, 10, 0):
            id_sessao = self.estudar_agora().get_json()["id"]
        with relogio_brasilia(2026, 10, 14, 10, 45):
            self.post(id_sessao, "concluir")
            metas = self.cliente.get("/metas", headers=self.headers).get_json()

        sequencia = SequenciaEstudo.query.filter_by(id_usuario=self.id_usuario).first()
        self.assertEqual(sequencia.ultimo_dia_estudado, date(2026, 10, 14))
        self.assertEqual(sequencia.sequencia_atual, 1)
        self.assertEqual(metas["diaria"]["minutos_estudados"], 45)
        self.assertEqual(metas["semanal"]["minutos_estudados"], 45)
        self.assertEqual(metas["diaria"]["percentual"], 100.0)
        self.assertEqual(metas["semanal"]["percentual"], 75.0)

    # --- Notificações -------------------------------------------------------------

    def test_jobs_ignoram_imediata_mesmo_esquecida(self):
        # RN01: passou do teto há horas e continua em andamento até o aluno decidir.
        iniciada = datetime.utcnow() - timedelta(hours=5)
        id_sessao = self.inserir_sessao(
            iniciada, timedelta(hours=4), StatusSessao.em_andamento,
            iniciada_em=iniciada, imediata=True, id_assunto=self.id_assunto,
        )

        job_lembretes_sessao()
        job_sessoes_atrasadas_e_perdidas()

        self.assertEqual(Notificacao.query.count(), 0)
        self.assertEqual(db.session.get(SessaoEstudo, id_sessao).status, StatusSessao.em_andamento)

    # --- Contexto do botão do Início ---------------------------------------------

    def test_contexto_sem_historico(self):
        self.assertEqual(self.contexto_do_botao(), {"id_assunto_sugerido": None, "sessao_em_andamento": None})

    def test_contexto_traz_a_sessao_em_andamento(self):
        id_sessao = self.estudar_agora().get_json()["id"]

        contexto = self.contexto_do_botao()

        self.assertEqual(contexto["sessao_em_andamento"]["id"], id_sessao)
        self.assertTrue(contexto["sessao_em_andamento"]["imediata"])
        self.assertEqual(contexto["id_assunto_sugerido"], self.id_assunto)

    def test_sugere_o_assunto_da_ultima_sessao_iniciada(self):
        id_materia = self.cliente.post("/materias", json={"nome": "História"}, headers=self.headers).get_json()["id"]
        id_outro = self.cliente.post(
            f"/materias/{id_materia}/assuntos", json={"nome": "Brasil Colônia"}, headers=self.headers
        ).get_json()["id"]
        agora = datetime.utcnow()
        # Mais antiga: Frações. Mais recente: Brasil Colônia.
        self.inserir_sessao(agora - timedelta(days=2), timedelta(hours=1), StatusSessao.concluida,
                            iniciada_em=agora - timedelta(days=2), id_assunto=self.id_assunto)
        self.inserir_sessao(agora - timedelta(days=1), timedelta(hours=1), StatusSessao.concluida,
                            iniciada_em=agora - timedelta(days=1), id_assunto=id_outro)
        # Pendente nunca iniciada não conta como "usada", mesmo sendo a mais nova.
        self.inserir_sessao(agora + timedelta(hours=2), timedelta(hours=1), StatusSessao.pendente,
                            id_assunto=self.id_assunto)

        self.assertEqual(self.contexto_do_botao()["id_assunto_sugerido"], id_outro)

    def test_contexto_exige_login(self):
        self.assertEqual(self.cliente.get("/sessoes/estudar-agora").status_code, 401)
        self.assertEqual(self.cliente.post("/sessoes/estudar-agora", json={}).status_code, 401)


if __name__ == "__main__":
    unittest.main()
