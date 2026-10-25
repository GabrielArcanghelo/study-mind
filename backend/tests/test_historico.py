"""
Testes do histórico de sessões (US07): GET /sessoes/historico.

Regras conferidas: filtros combinados, data de referência (concluida_em nas
concluídas, inicio_previsto nas demais), perdida efetiva, total e tempo do
filtro inteiro, paginação, isolamento entre alunos e validações.
"""

from datetime import datetime, timedelta

from app.extensions import db
from app.models import SessaoEstudo, StatusSessao

from tests.base import TesteComBanco, relogio_brasilia


def utc(dia, hora, minuto=0):
    """Horário de Brasília em outubro/2026 → UTC sem fuso (como no banco)."""
    return datetime(2026, 10, dia, hora, minuto) + timedelta(hours=3)


def z(dia, hora=0, minuto=0):
    """Mesmo instante de utc(), no formato da API (ISO 8601 com Z)."""
    return utc(dia, hora, minuto).isoformat() + "Z"


class TesteHistorico(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_usuario, self.headers = self.criar_usuario_logado()
        self.id_materia, self.id_assunto = self.criar_materia_e_assunto(self.headers)

    def outra_materia(self):
        """Cria "Física" → "Cinemática". Devolve (id da matéria, id do assunto)."""
        id_materia = self.cliente.post(
            "/materias", json={"nome": "Física"}, headers=self.headers
        ).get_json()["id"]
        id_assunto = self.cliente.post(
            f"/materias/{id_materia}/assuntos", json={"nome": "Cinemática"}, headers=self.headers
        ).get_json()["id"]
        return id_materia, id_assunto

    def concluida(self, iniciada_em, minutos, id_assunto=None, id_usuario=None):
        """Sessão concluída que começou em `iniciada_em` (UTC) e durou `minutos`."""
        concluida_em = iniciada_em + timedelta(minutes=minutos)
        return self._salvar(
            inicio_previsto=iniciada_em, fim_previsto=concluida_em, status=StatusSessao.concluida,
            iniciada_em=iniciada_em, concluida_em=concluida_em,
            id_assunto=id_assunto, id_usuario=id_usuario,
        )

    def com_status(self, status, inicio, minutos=30, id_assunto=None, imediata=False, id_usuario=None):
        return self._salvar(
            inicio_previsto=inicio, fim_previsto=inicio + timedelta(minutes=minutos),
            status=status, imediata=imediata, id_assunto=id_assunto, id_usuario=id_usuario,
        )

    def _salvar(self, id_assunto=None, id_usuario=None, imediata=False, **campos):
        sessao = SessaoEstudo(
            id_usuario=id_usuario or self.id_usuario, id_assunto=id_assunto,
            titulo="Estudo", imediata=imediata, **campos,
        )
        db.session.add(sessao)
        db.session.commit()
        return sessao

    def historico(self, headers=None, **consulta):
        resposta = self.cliente.get(
            "/sessoes/historico", query_string=consulta, headers=headers or self.headers
        )
        return resposta

    def corpo(self, **consulta):
        resposta = self.historico(**consulta)
        self.assertEqual(resposta.status_code, 200, resposta.get_json())
        return resposta.get_json()

    def ids(self, corpo):
        return [item["id"] for item in corpo["itens"]]


class PeriodoEMetasTest(TesteHistorico):
    def test_sessao_23h30_a_00h30_aparece_no_dia_da_conclusao_no_historico_e_nas_metas(self):
        self.concluida(utc(13, 23, 30), minutos=60)  # termina às 00h30 do dia 14

        dia_13 = self.corpo(de=z(13), ate=z(14))
        dia_14 = self.corpo(de=z(14), ate=z(15))

        self.assertEqual(dia_13["total"], 0)
        self.assertEqual(dia_13["itens"], [])
        self.assertEqual(dia_14["total"], 1)
        self.assertEqual(dia_14["tempo_total_segundos"], 3600)

        with relogio_brasilia(2026, 10, 14, 12, 0):
            metas = self.cliente.get("/metas", headers=self.headers).get_json()
        self.assertEqual(metas["diaria"]["minutos_estudados"] * 60, dia_14["tempo_total_segundos"])

        with relogio_brasilia(2026, 10, 13, 12, 0):
            metas = self.cliente.get("/metas", headers=self.headers).get_json()
        self.assertEqual(metas["diaria"]["minutos_estudados"], 0)  # igual ao dia 13 vazio

    def test_canceladas_e_perdidas_usam_inicio_previsto(self):
        cancelada = self.com_status(StatusSessao.cancelada, utc(14, 10))
        perdida = self.com_status(StatusSessao.perdida, utc(15, 10))

        self.assertEqual(self.ids(self.corpo(de=z(14), ate=z(15))), [cancelada.id])
        self.assertEqual(self.ids(self.corpo(de=z(15), ate=z(16))), [perdida.id])

    def test_de_e_inclusivo_e_ate_e_exclusivo(self):
        no_limite_inferior = self.com_status(StatusSessao.cancelada, utc(14, 0))
        no_limite_superior = self.com_status(StatusSessao.cancelada, utc(15, 0))
        concluida_no_fim = self.concluida(utc(14, 22, 30), minutos=90)  # termina às 00h00 do dia 15

        corpo = self.corpo(de=z(14), ate=z(15))

        self.assertEqual(self.ids(corpo), [no_limite_inferior.id])
        self.assertNotIn(no_limite_superior.id, self.ids(corpo))
        self.assertNotIn(concluida_no_fim.id, self.ids(corpo))

    def test_ordena_pela_data_de_referencia_mais_recente_primeiro(self):
        antiga = self.com_status(StatusSessao.cancelada, utc(10, 9))
        concluida_recente = self.concluida(utc(13, 8), minutos=30)
        meio = self.com_status(StatusSessao.perdida, utc(12, 9))

        self.assertEqual(self.ids(self.corpo()), [concluida_recente.id, meio.id, antiga.id])


class FiltrosTest(TesteHistorico):
    def test_filtros_combinados_exibem_so_o_que_atende_a_todos(self):
        id_fisica, assunto_fisica = self.outra_materia()
        alvo = self.concluida(utc(14, 9), minutos=30, id_assunto=self.id_assunto)
        self.concluida(utc(14, 10), minutos=30, id_assunto=assunto_fisica)            # outra matéria
        self.com_status(StatusSessao.cancelada, utc(14, 11), id_assunto=self.id_assunto)  # outro status
        self.concluida(utc(10, 9), minutos=30, id_assunto=self.id_assunto)            # outro período

        corpo = self.corpo(
            id_materia=self.id_materia, status="concluida", de=z(14), ate=z(15)
        )

        self.assertEqual(self.ids(corpo), [alvo.id])
        self.assertEqual(corpo["total"], 1)
        self.assertEqual(self.corpo(id_materia=id_fisica)["total"], 1)

    def test_id_materia_conta_so_as_sessoes_daquela_materia_no_total_e_no_tempo(self):
        _, assunto_fisica = self.outra_materia()
        # Mesmo período (dia 14): 2 de Matemática (30 + 45 min), 1 de Física (120 min)
        # e 1 cancelada de Matemática (não soma tempo, mas entra no total).
        self.concluida(utc(14, 8), minutos=30, id_assunto=self.id_assunto)
        self.concluida(utc(14, 10), minutos=45, id_assunto=self.id_assunto)
        self.concluida(utc(14, 13), minutos=120, id_assunto=assunto_fisica)
        self.com_status(StatusSessao.cancelada, utc(14, 16), id_assunto=self.id_assunto)

        sem_materia = self.corpo(de=z(14), ate=z(15))
        so_matematica = self.corpo(id_materia=self.id_materia, de=z(14), ate=z(15))

        self.assertEqual(sem_materia["total"], 4)
        self.assertEqual(sem_materia["tempo_total_segundos"], (30 + 45 + 120) * 60)
        self.assertEqual(so_matematica["total"], 3)
        self.assertEqual(so_matematica["tempo_total_segundos"], (30 + 45) * 60)
        self.assertEqual(len(so_matematica["itens"]), 3)

    def test_total_e_tempo_do_filtro_independem_da_pagina(self):
        for hora in (8, 9, 10):
            self.concluida(utc(14, hora), minutos=20, id_assunto=self.id_assunto)

        corpo = self.corpo(id_materia=self.id_materia, limite=1)

        self.assertEqual(len(corpo["itens"]), 1)
        self.assertEqual(corpo["total"], 3)
        self.assertEqual(corpo["tempo_total_segundos"], 3 * 20 * 60)

    def test_sessao_sem_assunto_some_com_filtro_de_materia_e_aparece_sem_ele(self):
        sem_assunto = self.concluida(utc(14, 9), minutos=30)

        self.assertEqual(self.corpo(id_materia=self.id_materia)["itens"], [])
        self.assertEqual(self.ids(self.corpo()), [sem_assunto.id])

    def test_status_perdida_inclui_pendente_vencida_que_o_job_ainda_nao_marcou(self):
        gravada = self.com_status(StatusSessao.perdida, utc(14, 8))
        vencida = self.com_status(StatusSessao.pendente, utc(14, 9))   # termina 09h30
        self.com_status(StatusSessao.cancelada, utc(14, 10))

        with relogio_brasilia(2026, 10, 14, 12, 0):
            corpo = self.corpo(status="perdida")

        self.assertCountEqual(self.ids(corpo), [gravada.id, vencida.id])

    def test_ficam_de_fora_pendente_futura_em_andamento_e_imediata_pendente(self):
        self.com_status(StatusSessao.pendente, utc(14, 15))                        # futura
        self.com_status(StatusSessao.em_andamento, utc(14, 11), imediata=True)
        self.com_status(StatusSessao.pendente, utc(14, 8), imediata=True)          # imediata pendente
        concluida = self.concluida(utc(14, 7), minutos=30)

        with relogio_brasilia(2026, 10, 14, 12, 0):
            corpo = self.corpo()

        self.assertEqual(self.ids(corpo), [concluida.id])

    def test_tempo_total_soma_so_as_concluidas(self):
        self.concluida(utc(14, 8), minutos=40)
        self.com_status(StatusSessao.cancelada, utc(14, 9), minutos=60)
        self.com_status(StatusSessao.perdida, utc(14, 10), minutos=60)

        corpo = self.corpo()

        self.assertEqual(corpo["total"], 3)
        self.assertEqual(corpo["tempo_total_segundos"], 40 * 60)

    def test_sessoes_de_outro_aluno_nao_aparecem_nem_somam(self):
        id_outro, _ = self.criar_usuario_logado("bia@teste.com")
        self.concluida(utc(14, 9), minutos=45, id_usuario=id_outro)

        corpo = self.corpo()

        self.assertEqual(corpo["itens"], [])
        self.assertEqual((corpo["total"], corpo["tempo_total_segundos"]), (0, 0))


class PaginacaoTest(TesteHistorico):
    def test_limite_offset_e_total(self):
        criadas = [self.concluida(utc(14, 6 + i), minutos=10) for i in range(5)]
        mais_recentes_primeiro = [s.id for s in reversed(criadas)]

        pagina_1 = self.corpo(limite=2, offset=0)
        pagina_2 = self.corpo(limite=2, offset=2)
        pagina_3 = self.corpo(limite=2, offset=4)

        self.assertEqual(self.ids(pagina_1), mais_recentes_primeiro[0:2])
        self.assertEqual(self.ids(pagina_2), mais_recentes_primeiro[2:4])
        self.assertEqual(self.ids(pagina_3), mais_recentes_primeiro[4:5])
        for pagina in (pagina_1, pagina_2, pagina_3):
            self.assertEqual(pagina["total"], 5)
        self.assertEqual((pagina_2["limite"], pagina_2["offset"]), (2, 2))

    def test_desempate_estavel_por_id_com_datas_iguais(self):
        iguais = [self.com_status(StatusSessao.cancelada, utc(14, 9)) for _ in range(3)]

        ids = self.ids(self.corpo())

        self.assertEqual(ids, sorted((s.id for s in iguais), reverse=True))

    def test_limite_padrao_e_20(self):
        for i in range(22):
            self.com_status(StatusSessao.cancelada, utc(1, 0) + timedelta(hours=i))

        corpo = self.corpo()

        self.assertEqual(len(corpo["itens"]), 20)
        self.assertEqual((corpo["limite"], corpo["total"]), (20, 22))


class ValidacaoTest(TesteHistorico):
    def test_parametros_invalidos_devolvem_400(self):
        casos = [
            {"status": "pendente"},
            {"status": "em_andamento"},
            {"status": "qualquer"},
            {"limite": 0},
            {"limite": 51},
            {"limite": "abc"},
            {"offset": -1},
            {"id_materia": "x"},
            {"de": "ontem"},
            {"ate": "amanha"},
            {"de": z(15), "ate": z(14)},
            {"de": z(14), "ate": z(14)},
        ]
        for consulta in casos:
            with self.subTest(consulta=consulta):
                resposta = self.historico(**consulta)
                self.assertEqual(resposta.status_code, 400)
                self.assertIn("erro", resposta.get_json())

    def test_aceita_data_com_z_e_milissegundos(self):
        self.concluida(utc(14, 9), minutos=30)

        corpo = self.corpo(de="2026-10-14T03:00:00.000Z", ate="2026-10-15T03:00:00.000Z")

        self.assertEqual(corpo["total"], 1)

    def test_aceita_data_com_offset_de_fuso(self):
        self.concluida(utc(14, 9), minutos=30)

        corpo = self.corpo(de="2026-10-14T00:00:00-03:00", ate="2026-10-15T00:00:00-03:00")

        self.assertEqual(corpo["total"], 1)

    def test_resposta_usa_o_mesmo_formato_de_sessao_com_z(self):
        self.concluida(utc(14, 9), minutos=30, id_assunto=self.id_assunto)

        item = self.corpo()["itens"][0]

        self.assertEqual(item["status"], "concluida")
        self.assertEqual(item["id_assunto"], self.id_assunto)
        self.assertTrue(item["concluida_em"].endswith("Z"))

    def test_sem_token_e_401(self):
        self.assertEqual(self.cliente.get("/sessoes/historico").status_code, 401)

    def test_rota_nao_conflita_com_detalhe_da_sessao(self):
        sessao = self.concluida(utc(14, 9), minutos=30)

        detalhe = self.cliente.get(f"/sessoes/{sessao.id}", headers=self.headers)

        self.assertEqual(detalhe.status_code, 200)
        self.assertEqual(detalhe.get_json()["id"], sessao.id)
