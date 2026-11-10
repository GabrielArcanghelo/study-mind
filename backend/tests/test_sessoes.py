"""
Testes do ciclo de vida das sessões de estudo:
  A) cancelar uma sessão em andamento
  B) tempo estudado limitado à duração planejada
  C) não iniciar sessão cujo horário já terminou
  e a sequência contada no dia do aluno em que a sessão terminou de fato.

As sessões com horário no passado são inseridas direto no banco, porque o
POST /sessoes recusa agendar no passado.
"""

import unittest
from datetime import date, datetime, timedelta

from app.extensions import db
from app.models import SequenciaEstudo, SessaoEstudo, StatusSessao
from app.utils.datas import agora_utc

from tests.base import TesteComBanco, relogio_brasilia

UMA_HORA = timedelta(hours=1)


class SessoesTest(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_usuario, self.headers = self.criar_usuario_logado()

    def criar_sessao(self, inicio, status=StatusSessao.pendente, iniciada_em=None, duracao=UMA_HORA):
        sessao = SessaoEstudo(
            id_usuario=self.id_usuario,
            titulo="Revisar frações",
            inicio_previsto=inicio,
            fim_previsto=inicio + duracao,
            status=status,
            iniciada_em=iniciada_em,
        )
        db.session.add(sessao)
        db.session.commit()
        return sessao.id

    def em_andamento(self, iniciada_ha):
        """Sessão de 1 h iniciada há `iniciada_ha` (agendada para o mesmo instante)."""
        inicio = agora_utc() - iniciada_ha
        return self.criar_sessao(inicio, StatusSessao.em_andamento, iniciada_em=inicio)

    def post(self, id_sessao, acao):
        return self.cliente.post(f"/sessoes/{id_sessao}/{acao}", headers=self.headers)

    def sequencia_registrada(self):
        return SequenciaEstudo.query.filter_by(id_usuario=self.id_usuario).first()

    # --- A: cancelar em andamento -------------------------------------------

    def test_cancelar_em_andamento_nao_conta_tempo_nem_sequencia(self):
        id_sessao = self.em_andamento(iniciada_ha=timedelta(minutes=10))

        resposta = self.post(id_sessao, "cancelar")

        self.assertEqual(resposta.status_code, 200, resposta.get_json())
        corpo = resposta.get_json()
        self.assertEqual(corpo["status"], "cancelada")
        self.assertIsNotNone(corpo["iniciada_em"])
        self.assertIsNone(corpo["concluida_em"])
        self.assertIsNone(self.sequencia_registrada())

    def test_cancelar_pendente_continua_permitido(self):
        id_sessao = self.criar_sessao(agora_utc() + UMA_HORA)

        self.assertEqual(self.post(id_sessao, "cancelar").status_code, 200)

    def test_cancelar_concluida_e_recusado(self):
        id_sessao = self.criar_sessao(agora_utc() - 2 * UMA_HORA, StatusSessao.concluida)

        self.assertEqual(self.post(id_sessao, "cancelar").status_code, 409)

    # --- B: tempo estudado limitado -----------------------------------------

    def test_concluir_muito_depois_limita_o_tempo_a_duracao(self):
        id_sessao = self.em_andamento(iniciada_ha=timedelta(hours=5))

        resposta = self.post(id_sessao, "concluir")

        self.assertEqual(resposta.status_code, 200, resposta.get_json())
        corpo = resposta.get_json()
        self.assertEqual(corpo["tempo_estudado_segundos"], 3600)
        self.assertEqual(corpo["status"], "concluida")
        self.assertIsNotNone(self.sequencia_registrada())

    def test_concluir_antes_do_fim_registra_o_tempo_real(self):
        id_sessao = self.em_andamento(iniciada_ha=timedelta(minutes=10))

        corpo = self.post(id_sessao, "concluir").get_json()

        self.assertAlmostEqual(corpo["tempo_estudado_segundos"], 600, delta=5)

    def test_limite_conta_a_partir_do_inicio_real(self):
        # Agendada há 90 min e iniciada há 60 min (30 min de atraso): o timer
        # de 1 h termina agora, então o tempo estudado é a hora cheia.
        agora = agora_utc()
        id_sessao = self.criar_sessao(
            agora - timedelta(minutes=90),
            StatusSessao.em_andamento,
            iniciada_em=agora - timedelta(minutes=60),
        )

        corpo = self.post(id_sessao, "concluir").get_json()

        # Não é cortado em fim_previsto (que daria só 30 min).
        self.assertAlmostEqual(corpo["tempo_estudado_segundos"], 3600, delta=5)

    # --- Sequência no dia em que a sessão terminou -------------------------

    def concluir_sessao_da_noite_de_13_as_0h10(self):
        """Sessão das 23h às 23h59 de 13/10 (Brasília), concluída às 00h10 de 14/10."""
        inicio = datetime(2026, 10, 14, 2, 0)  # 23h00 de 13/10 em UTC
        id_sessao = self.criar_sessao(
            inicio, StatusSessao.em_andamento, iniciada_em=inicio, duracao=timedelta(minutes=59)
        )
        with relogio_brasilia(2026, 10, 14, 0, 10):
            return self.post(id_sessao, "concluir")

    def registrar_sequencia(self, ultimo_dia, atual):
        db.session.add(SequenciaEstudo(
            id_usuario=self.id_usuario, ultimo_dia_estudado=ultimo_dia,
            sequencia_atual=atual, maior_sequencia=atual,
        ))
        db.session.commit()

    def test_sessao_concluida_apos_meia_noite_conta_no_dia_em_que_terminou(self):
        resposta = self.concluir_sessao_da_noite_de_13_as_0h10()

        self.assertEqual(resposta.status_code, 200, resposta.get_json())
        self.assertEqual(resposta.get_json()["tempo_estudado_segundos"], 59 * 60)
        registro = self.sequencia_registrada()
        self.assertEqual(registro.ultimo_dia_estudado, date(2026, 10, 13))
        self.assertEqual(registro.sequencia_atual, 1)

    def test_dia_13_continua_a_sequencia_que_vinha_do_dia_12(self):
        self.registrar_sequencia(date(2026, 10, 12), atual=3)

        self.concluir_sessao_da_noite_de_13_as_0h10()

        registro = self.sequencia_registrada()
        self.assertEqual(registro.ultimo_dia_estudado, date(2026, 10, 13))
        self.assertEqual(registro.sequencia_atual, 4)

    def test_dia_13_retroativo_estende_a_sequencia_que_comecou_no_14(self):
        # Ex.: revisou um flashcard às 00h05 de 14/10, antes de concluir a sessão.
        self.registrar_sequencia(date(2026, 10, 14), atual=1)

        self.concluir_sessao_da_noite_de_13_as_0h10()

        registro = self.sequencia_registrada()
        self.assertEqual(registro.ultimo_dia_estudado, date(2026, 10, 14))
        self.assertEqual(registro.sequencia_atual, 2)
        self.assertEqual(registro.maior_sequencia, 2)

    def test_dia_13_ja_contado_nao_altera_a_sequencia(self):
        self.registrar_sequencia(date(2026, 10, 14), atual=2)  # 13 e 14

        self.concluir_sessao_da_noite_de_13_as_0h10()

        registro = self.sequencia_registrada()
        self.assertEqual(registro.ultimo_dia_estudado, date(2026, 10, 14))
        self.assertEqual(registro.sequencia_atual, 2)

    # --- C: não iniciar sessão vencida --------------------------------------

    def test_iniciar_sessao_vencida_e_recusado(self):
        id_sessao = self.criar_sessao(agora_utc() - 2 * UMA_HORA)

        resposta = self.post(id_sessao, "iniciar")

        self.assertEqual(resposta.status_code, 409)
        self.assertIn("já terminou", resposta.get_json()["erro"])
        self.assertEqual(db.session.get(SessaoEstudo, id_sessao).status, StatusSessao.pendente)

    def test_iniciar_atrasada_dentro_do_horario_e_permitido(self):
        id_sessao = self.criar_sessao(agora_utc() - timedelta(minutes=30))

        resposta = self.post(id_sessao, "iniciar")

        self.assertEqual(resposta.status_code, 200, resposta.get_json())
        corpo = resposta.get_json()
        self.assertEqual(corpo["status"], "em_andamento")
        # O timer é a duração completa, mesmo começando com atraso.
        self.assertEqual(corpo["segundos_restantes"], 3600)


if __name__ == "__main__":
    unittest.main()
