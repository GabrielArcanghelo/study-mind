"""
Testes das metas de estudo (US05, US08, RN04) com relógio simulado.

Calendário usado: 12/10/2026 é segunda, 18/10 é domingo e 19/10 é a segunda
seguinte. As sessões concluídas são inseridas direto no banco (como em
test_sessoes.py); os horários são escritos em Brasília e convertidos para UTC.
"""

import unittest
from datetime import datetime, timedelta

from app.extensions import db
from app.models import SessaoEstudo, StatusSessao

from tests.base import TesteComBanco, relogio_brasilia


def utc(dia, hora, minuto=0):
    """Horário de Brasília em outubro/2026 → UTC sem fuso (como no banco)."""
    return datetime(2026, 10, dia, hora, minuto) + timedelta(hours=3)


class TesteMetas(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_usuario, self.headers = self.criar_usuario_logado()

    def salvar(self, corpo, headers=None):
        return self.cliente.put("/metas", json=corpo, headers=headers or self.headers)

    def metas(self, headers=None):
        return self.cliente.get("/metas", headers=headers or self.headers).get_json()

    def sessao(self, concluida_em, minutos=None, segundos=None, status=StatusSessao.concluida,
               id_usuario=None):
        """Sessão que durou `minutos` (ou `segundos`) e terminou em `concluida_em` (UTC)."""
        duracao = timedelta(minutes=minutos or 0, seconds=segundos or 0)
        iniciada_em = concluida_em - duracao
        db.session.add(SessaoEstudo(
            id_usuario=id_usuario or self.id_usuario,
            titulo="Estudo",
            inicio_previsto=iniciada_em,
            fim_previsto=concluida_em,
            status=status,
            iniciada_em=iniciada_em,
            concluida_em=concluida_em if status == StatusSessao.concluida else None,
        ))
        db.session.commit()


class ValidacaoMetasTest(TesteMetas):
    def test_valores_invalidos_sao_recusados(self):
        casos = [
            {"meta_diaria_minutos": 0},
            {"meta_diaria_minutos": -10},
            {"meta_diaria_minutos": 721},
            {"meta_semanal_minutos": 5041},
            {"meta_diaria_minutos": 1.5},
            {"meta_diaria_minutos": "30"},
            {"meta_diaria_minutos": True},
            {},
            {"outro_campo": 30},
        ]
        for corpo in casos:
            with self.subTest(corpo=corpo):
                resposta = self.salvar(corpo)
                self.assertEqual(resposta.status_code, 400, resposta.get_json())
                self.assertIn("erro", resposta.get_json())

    def test_corpo_que_nao_e_objeto_e_recusado(self):
        resposta = self.salvar([30])

        self.assertEqual(resposta.status_code, 400)
        self.assertIn("erro", resposta.get_json())

    def test_limites_exatos_sao_aceitos(self):
        for diaria, semanal in ((1, 1), (720, 5040)):
            with self.subTest(diaria=diaria, semanal=semanal):
                resposta = self.salvar({"meta_diaria_minutos": diaria, "meta_semanal_minutos": semanal})
                self.assertEqual(resposta.status_code, 200, resposta.get_json())
                corpo = resposta.get_json()
                self.assertEqual(corpo["diaria"]["meta_minutos"], diaria)
                self.assertEqual(corpo["semanal"]["meta_minutos"], semanal)

    def test_sem_token_e_401(self):
        self.assertEqual(self.cliente.get("/metas").status_code, 401)
        self.assertEqual(self.cliente.put("/metas", json={"meta_diaria_minutos": 30}).status_code, 401)


class DefinirMetasTest(TesteMetas):
    def test_sem_meta_percentual_nulo_mas_minutos_informados(self):
        with relogio_brasilia(2026, 10, 14, 12, 0):
            self.sessao(utc(14, 11), minutos=25)
            corpo = self.metas()

        self.assertEqual(corpo["diaria"], {"meta_minutos": None, "minutos_estudados": 25, "percentual": None})
        self.assertEqual(corpo["semanal"], {"meta_minutos": None, "minutos_estudados": 25, "percentual": None})

    def test_campo_ausente_nao_muda_e_null_remove(self):
        self.salvar({"meta_diaria_minutos": 60, "meta_semanal_minutos": 300})

        corpo = self.salvar({"meta_diaria_minutos": 90}).get_json()
        self.assertEqual(corpo["diaria"]["meta_minutos"], 90)
        self.assertEqual(corpo["semanal"]["meta_minutos"], 300)

        corpo = self.salvar({"meta_semanal_minutos": None}).get_json()
        self.assertEqual(corpo["diaria"]["meta_minutos"], 90)
        self.assertIsNone(corpo["semanal"]["meta_minutos"])
        self.assertIsNone(corpo["semanal"]["percentual"])

    def test_metas_de_outro_aluno_nao_aparecem(self):
        _, headers_outro = self.criar_usuario_logado("bia@teste.com")
        self.salvar({"meta_diaria_minutos": 60}, headers=headers_outro)

        self.assertIsNone(self.metas()["diaria"]["meta_minutos"])


class ProgressoMetasTest(TesteMetas):
    def setUp(self):
        super().setUp()
        self.salvar({"meta_diaria_minutos": 60, "meta_semanal_minutos": 300})

    def test_so_sessoes_concluidas_contam(self):
        self.sessao(utc(14, 9), minutos=45)
        self.sessao(utc(14, 10), minutos=30, status=StatusSessao.cancelada)
        self.sessao(utc(14, 11), minutos=30, status=StatusSessao.perdida)
        self.sessao(utc(14, 12), minutos=30, status=StatusSessao.em_andamento)

        with relogio_brasilia(2026, 10, 14, 13, 0):
            corpo = self.metas()

        self.assertEqual(corpo["diaria"], {"meta_minutos": 60, "minutos_estudados": 45, "percentual": 75.0})
        self.assertEqual(corpo["semanal"]["minutos_estudados"], 45)
        self.assertEqual(corpo["semanal"]["percentual"], 15.0)

    def test_segundos_sao_somados_antes_de_virar_minutos(self):
        self.sessao(utc(14, 9), segundos=90)
        self.sessao(utc(14, 10), segundos=90)

        with relogio_brasilia(2026, 10, 14, 13, 0):
            self.assertEqual(self.metas()["diaria"]["minutos_estudados"], 3)

    def test_sessoes_de_outro_aluno_nao_contam(self):
        id_outro, _ = self.criar_usuario_logado("bia@teste.com")
        self.sessao(utc(14, 9), minutos=45, id_usuario=id_outro)

        with relogio_brasilia(2026, 10, 14, 13, 0):
            self.assertEqual(self.metas()["diaria"]["minutos_estudados"], 0)

    def test_acima_de_100_por_cento_mostra_o_valor_real(self):
        self.sessao(utc(14, 9), minutos=72)

        with relogio_brasilia(2026, 10, 14, 13, 0):
            self.assertEqual(self.metas()["diaria"]["percentual"], 120.0)

    def test_mudar_a_meta_no_meio_da_semana_usa_o_valor_novo(self):
        self.sessao(utc(13, 9), minutos=150)

        with relogio_brasilia(2026, 10, 14, 13, 0):
            self.assertEqual(self.metas()["semanal"]["percentual"], 50.0)
            corpo = self.salvar({"meta_semanal_minutos": 600}).get_json()

        self.assertEqual(corpo["semanal"]["percentual"], 25.0)

    def test_concluir_pela_rota_conta_o_tempo_limitado_a_duracao(self):
        # Sessão de 30 min iniciada às 10h e concluída só às 12h: conta 30 min (correção B).
        inicio = utc(14, 10)
        sessao = SessaoEstudo(
            id_usuario=self.id_usuario, titulo="Estudo", inicio_previsto=inicio,
            fim_previsto=inicio + timedelta(minutes=30), status=StatusSessao.em_andamento,
            iniciada_em=inicio,
        )
        db.session.add(sessao)
        db.session.commit()

        with relogio_brasilia(2026, 10, 14, 12, 0):
            resposta = self.cliente.post(f"/sessoes/{sessao.id}/concluir", headers=self.headers)
            self.assertEqual(resposta.status_code, 200, resposta.get_json())
            corpo = self.metas()

        self.assertEqual(corpo["diaria"]["minutos_estudados"], 30)
        self.assertEqual(corpo["diaria"]["percentual"], 50.0)


class ViradaDoDiaTest(TesteMetas):
    """Sessões concluídas às 23h30 de terça (13/10) e às 00h30 de quarta (14/10)."""

    def setUp(self):
        super().setUp()
        self.salvar({"meta_diaria_minutos": 60})
        self.sessao(utc(13, 23, 30), minutos=20)
        self.sessao(utc(14, 0, 30), minutos=40)

    def test_as_23h30_hoje_tem_so_a_sessao_do_dia_13(self):
        with relogio_brasilia(2026, 10, 13, 23, 30):
            corpo = self.metas()

        self.assertEqual(corpo["diaria"]["minutos_estudados"], 20)

    def test_as_00h30_hoje_tem_so_a_sessao_do_dia_14_e_a_semana_as_duas(self):
        with relogio_brasilia(2026, 10, 14, 0, 30):
            corpo = self.metas()

        self.assertEqual(corpo["diaria"]["minutos_estudados"], 40)
        self.assertEqual(corpo["semanal"]["minutos_estudados"], 60)
        self.assertEqual(corpo["inicio_semana"], "2026-10-12")


class ViradaDaSemanaTest(TesteMetas):
    """Sessões concluídas no domingo 18/10 às 23h30 e na segunda 19/10 às 00h30."""

    def setUp(self):
        super().setUp()
        self.salvar({"meta_semanal_minutos": 300})
        self.sessao(utc(12, 9), minutos=100)       # segunda de manhã, mesma semana do domingo
        self.sessao(utc(18, 23, 30), minutos=50)
        self.sessao(utc(19, 0, 30), minutos=30)

    def test_domingo_23h30_a_semana_inclui_a_sessao_de_domingo(self):
        with relogio_brasilia(2026, 10, 18, 23, 30):
            corpo = self.metas()

        self.assertEqual(corpo["inicio_semana"], "2026-10-12")
        self.assertEqual(corpo["semanal"]["minutos_estudados"], 150)
        self.assertEqual(corpo["semanal"]["percentual"], 50.0)

    def test_segunda_00h30_a_semana_nova_tem_so_a_sessao_de_segunda(self):
        with relogio_brasilia(2026, 10, 19, 0, 30):
            corpo = self.metas()

        self.assertEqual(corpo["inicio_semana"], "2026-10-19")
        self.assertEqual(corpo["semanal"]["minutos_estudados"], 30)
        self.assertEqual(corpo["semanal"]["percentual"], 10.0)


class DashboardComMetasTest(TesteMetas):
    def test_dashboard_traz_as_mesmas_metas_de_get_metas(self):
        self.salvar({"meta_diaria_minutos": 60})
        self.sessao(utc(14, 9), minutos=15)

        with relogio_brasilia(2026, 10, 14, 13, 0):
            dashboard = self.cliente.get("/dashboard", headers=self.headers).get_json()
            metas = self.metas()

        self.assertEqual(dashboard["metas"], metas)
        self.assertEqual(dashboard["metas"]["diaria"]["percentual"], 25.0)


if __name__ == "__main__":
    unittest.main()
