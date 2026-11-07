"""
Testes do "dia do aluno" (UTC-3 fixo) com relógio simulado.

O caso crítico é entre 21h e 23h59 em Brasília: em UTC já é o dia seguinte,
mas para o aluno ainda é "hoje". Cada teste fixa o relógio com relogio_brasilia().
"""

import unittest
from datetime import date, datetime

from app.extensions import db
from app.models import DominioAssunto, Flashcard, Notificacao, UsoIA
from app.services.chat_service import _fn_consultar_desempenho
from app.services.uso_ia_service import reservar_uso, uso_de_hoje
from app.services.notificacao_service import job_sequencia_em_risco
from app.utils.datas import agora_aluno, hoje_aluno

from tests.base import TesteComBanco, relogio_brasilia

D13, D14, D15 = date(2026, 10, 13), date(2026, 10, 14), date(2026, 10, 15)


class HojeAlunoTest(unittest.TestCase):
    def test_hoje_aluno_vira_o_dia_a_meia_noite_de_brasilia(self):
        casos = [
            ((13, 20, 59), D13, "20h59 (23h59 UTC)"),
            ((13, 21, 0), D13, "21h00 (00h00 UTC do dia 14, onde date.today() em UTC errava)"),
            ((13, 23, 30), D13, "23h30"),
            ((14, 0, 30), D14, "00h30"),
        ]
        for (dia, hora, minuto), esperado, rotulo in casos:
            with self.subTest(rotulo), relogio_brasilia(2026, 10, dia, hora, minuto):
                self.assertEqual(hoje_aluno(), esperado)

    def test_agora_aluno_devolve_horario_de_brasilia(self):
        with relogio_brasilia(2026, 10, 13, 23, 30):
            self.assertEqual(agora_aluno(), datetime(2026, 10, 13, 23, 30))


class TesteComAluno(TesteComBanco):
    """Usuário logado com uma matéria e um assunto prontos."""

    def setUp(self):
        super().setUp()
        self.id_usuario, self.headers = self.criar_usuario_logado()
        _, self.id_assunto = self.criar_materia_e_assunto(self.headers)

    def criar_flashcard(self, proxima_revisao):
        card = Flashcard(
            id_assunto=self.id_assunto, pergunta="P?", resposta="R", proxima_revisao=proxima_revisao
        )
        db.session.add(card)
        db.session.commit()
        return card.id

    def revisar(self, id_card, qualidade=5):
        return self.cliente.post(
            f"/flashcards/{id_card}/revisar", json={"qualidade": qualidade}, headers=self.headers
        ).get_json()

    def fila_de_revisao(self):
        lista = self.cliente.get("/flashcards/revisao", headers=self.headers).get_json()
        return sorted(card["id"] for card in lista)

    def estudar_em(self, dia, hora, minuto):
        """Revisa um flashcard no horário indicado (conta como estudo do dia)."""
        id_card = self.criar_flashcard(proxima_revisao=D13)
        with relogio_brasilia(2026, 10, dia, hora, minuto):
            self.revisar(id_card)

    def sequencia(self):
        return self.cliente.get("/dashboard", headers=self.headers).get_json()["sequencia"]


class FlashcardsDiaAlunoTest(TesteComAluno):
    def setUp(self):
        super().setUp()
        self.id_card_dia_13 = self.criar_flashcard(proxima_revisao=D13)
        self.id_card_dia_14 = self.criar_flashcard(proxima_revisao=D14)

    def test_fila_as_23h30_do_dia_13_tem_so_o_card_do_dia_13(self):
        with relogio_brasilia(2026, 10, 13, 23, 30):
            self.assertEqual(self.fila_de_revisao(), [self.id_card_dia_13])

    def test_fila_as_00h30_do_dia_14_tem_os_dois_cards(self):
        with relogio_brasilia(2026, 10, 14, 0, 30):
            self.assertEqual(
                self.fila_de_revisao(), sorted([self.id_card_dia_13, self.id_card_dia_14])
            )

    def test_sm2_as_23h30_do_dia_13_agenda_para_o_dia_14(self):
        with relogio_brasilia(2026, 10, 13, 23, 30):
            corpo = self.revisar(self.id_card_dia_13)

        self.assertEqual(corpo.get("proxima_revisao"), "2026-10-14", corpo)

    def test_sm2_as_00h30_do_dia_14_agenda_para_o_dia_15(self):
        with relogio_brasilia(2026, 10, 14, 0, 30):
            corpo = self.revisar(self.id_card_dia_14)

        self.assertEqual(corpo.get("proxima_revisao"), "2026-10-15", corpo)


class SequenciaDiaAlunoTest(TesteComAluno):
    def setUp(self):
        super().setUp()
        # Estudou às 23h30 do dia 13 e às 00h30 do dia 14: dois dias diferentes.
        self.estudar_em(13, 23, 30)
        self.estudar_em(14, 0, 30)

    def test_estudos_23h30_e_00h30_contam_como_dois_dias(self):
        with relogio_brasilia(2026, 10, 14, 0, 30):
            sequencia = self.sequencia()

        self.assertEqual(sequencia["sequencia_atual"], 2, sequencia)
        self.assertTrue(sequencia["estudou_hoje"], sequencia)

    def test_23h30_do_dia_14_ainda_conta_como_estudou_hoje(self):
        with relogio_brasilia(2026, 10, 14, 23, 30):
            sequencia = self.sequencia()

        self.assertTrue(sequencia["estudou_hoje"], sequencia)
        self.assertFalse(sequencia["em_risco"], sequencia)

    def test_00h30_do_dia_15_sequencia_em_risco(self):
        with relogio_brasilia(2026, 10, 15, 0, 30):
            sequencia = self.sequencia()

        self.assertEqual(sequencia["sequencia_atual"], 2, sequencia)
        self.assertTrue(sequencia["em_risco"], sequencia)
        self.assertFalse(sequencia["estudou_hoje"], sequencia)

    def test_um_dia_inteiro_sem_estudar_zera_a_sequencia(self):
        with relogio_brasilia(2026, 10, 16, 0, 30):
            sequencia = self.sequencia()

        self.assertEqual(sequencia["sequencia_atual"], 0, sequencia)


class LimiteChatDiaAlunoTest(TesteComAluno):
    def test_uso_as_23h30_conta_no_dia_13_e_zera_a_meia_noite(self):
        with relogio_brasilia(2026, 10, 13, 23, 30):
            reserva = reservar_uso(self.id_usuario)
            self.assertEqual(reserva.data, D13)
            self.assertEqual(uso_de_hoje(self.id_usuario), 1)

        self.assertEqual(UsoIA.query.filter_by(id_usuario=self.id_usuario).one().data, D13)

        with relogio_brasilia(2026, 10, 14, 0, 30):
            self.assertEqual(uso_de_hoje(self.id_usuario), 0)

    def test_default_de_uso_ia_data_usa_o_dia_do_aluno(self):
        with relogio_brasilia(2026, 10, 20, 23, 30):
            db.session.add(UsoIA(id_usuario=self.id_usuario, total_requisicoes=0, tokens_utilizados=0))
            db.session.commit()

        self.assertEqual(UsoIA.query.one().data, date(2026, 10, 20))


class ConsultarDesempenhoDiaAlunoTest(TesteComAluno):
    def test_estudo_as_22h_do_dia_13_aparece_como_dia_13(self):
        db.session.add(DominioAssunto(
            id_usuario=self.id_usuario, id_assunto=self.id_assunto, coeficiente_dominio=50,
            total_interacoes=1, interacoes_corretas=1,
            ultima_vez_estudado=datetime(2026, 10, 14, 1, 0),  # 22h00 do dia 13 em Brasília
        ))
        db.session.commit()

        resultado = _fn_consultar_desempenho({}, {"id_usuario": self.id_usuario})

        self.assertEqual(resultado["assuntos"][0]["ultima_vez_estudado"], "2026-10-13")


class NotificacaoSequenciaDiaAlunoTest(TesteComAluno):
    def setUp(self):
        super().setUp()
        # Último dia estudado = 14/10 com sequência 2: no dia 15 ela está em risco.
        self.estudar_em(13, 23, 30)
        self.estudar_em(14, 0, 30)

    def rodar_job_em(self, dia, hora, minuto):
        with relogio_brasilia(2026, 10, dia, hora, minuto):
            job_sequencia_em_risco()
        notificacoes = Notificacao.query.filter_by(tipo="sequencia_em_risco").all()
        return sorted(n.chave for n in notificacoes)

    def test_antes_das_20h_nao_avisa(self):
        self.assertEqual(self.rodar_job_em(15, 19, 0), [])

    def test_20h30_avisa_com_o_dia_do_aluno_na_chave(self):
        # 20h30 em Brasília = 23h30 UTC: ainda dia 15 nos dois fusos.
        self.assertEqual(
            self.rodar_job_em(15, 20, 30), [f"sequencia:{self.id_usuario}:2026-10-15:aviso"]
        )

    def test_22h30_ultima_chance_com_o_dia_do_aluno_na_chave(self):
        # 22h30 em Brasília = 01h30 UTC do dia 16: a chave precisa dizer dia 15.
        self.assertEqual(
            self.rodar_job_em(15, 22, 30), [f"sequencia:{self.id_usuario}:2026-10-15:final"]
        )

    def test_noite_inteira_gera_aviso_e_ultima_chance_do_mesmo_dia(self):
        self.rodar_job_em(15, 19, 0)
        self.rodar_job_em(15, 20, 30)

        self.assertEqual(self.rodar_job_em(15, 22, 30), [
            f"sequencia:{self.id_usuario}:2026-10-15:aviso",
            f"sequencia:{self.id_usuario}:2026-10-15:final",
        ])


if __name__ == "__main__":
    unittest.main()
