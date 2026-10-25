"""
Testes do Bloco 13: avisos de meta diária e semanal, convivência com os avisos
de sequência e a função consultar_metas do chat (US10, US11, RN05).

Outubro/2026: dia 14 é quarta, 16 é sexta, 17 é sábado, 18 é domingo e a
semana do dia 14 começa na segunda, 12.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_avisos_metas -v
"""

from datetime import date, datetime, timedelta

from app.extensions import db
from app.models import MetaEstudo, Notificacao, SequenciaEstudo, SessaoEstudo, StatusSessao
from app.services.chat_service import _definir_intencao, _fn_consultar_metas, _instrucao_sistema
from app.services.notificacao_service import job_avisos_da_noite, job_meta_semanal
from app.models import IntencaoMensagem

from tests.base import TesteComBanco, relogio_brasilia


def utc(dia, hora, minuto=0):
    """Horário de Brasília em outubro/2026 → UTC sem fuso (como no banco)."""
    return datetime(2026, 10, dia, hora, minuto) + timedelta(hours=3)


class TesteAvisosMetas(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_usuario, _ = self.criar_usuario_logado()

    def definir_metas(self, diaria=None, semanal=None, id_usuario=None):
        db.session.add(MetaEstudo(
            id_usuario=id_usuario or self.id_usuario,
            meta_diaria_minutos=diaria,
            meta_semanal_minutos=semanal,
            atualizado_em=utc(12, 8),
        ))
        db.session.commit()

    def sessao(self, concluida_em, minutos, status=StatusSessao.concluida):
        """Sessão de `minutos` que terminou em `concluida_em` (UTC). Em andamento: sem concluida_em."""
        iniciada_em = concluida_em - timedelta(minutes=minutos)
        db.session.add(SessaoEstudo(
            id_usuario=self.id_usuario,
            titulo="Estudo",
            inicio_previsto=iniciada_em,
            fim_previsto=concluida_em,
            status=status,
            iniciada_em=iniciada_em,
            concluida_em=concluida_em if status == StatusSessao.concluida else None,
        ))
        db.session.commit()

    def sequencia_em_risco_no_dia(self, dia, dias_seguidos=5):
        """Último dia estudado = ontem: a sequência está em risco no `dia`."""
        db.session.add(SequenciaEstudo(
            id_usuario=self.id_usuario,
            sequencia_atual=dias_seguidos,
            maior_sequencia=dias_seguidos,
            ultimo_dia_estudado=date(2026, 10, dia - 1),
        ))
        db.session.commit()

    def noite(self, dia, hora, minuto=0):
        with relogio_brasilia(2026, 10, dia, hora, minuto):
            job_avisos_da_noite()

    def semana(self, dia, hora, minuto=0):
        with relogio_brasilia(2026, 10, dia, hora, minuto):
            job_meta_semanal()

    def notificacoes(self, tipo=None):
        consulta = Notificacao.query.filter_by(id_usuario=self.id_usuario)
        if tipo:
            consulta = consulta.filter_by(tipo=tipo)
        return consulta.order_by(Notificacao.id).all()


class MetaDiariaTest(TesteAvisosMetas):
    def test_21h_com_meta_pendente_avisa_quanto_falta(self):
        self.definir_metas(diaria=60)
        self.sessao(utc(14, 10), minutos=20)

        self.noite(14, 21, 0)

        (aviso,) = self.notificacoes()
        self.assertEqual(aviso.tipo, "meta_diaria")
        self.assertEqual(aviso.chave, f"meta:diaria:{self.id_usuario}:2026-10-14")
        self.assertIn("40 min", aviso.corpo)
        self.assertEqual(aviso.agendado_para, utc(14, 21))  # relógio do sistema, não utcnow()

    def test_quem_cumpriu_a_meta_nao_recebe_aviso(self):
        self.definir_metas(diaria=60)
        self.sessao(utc(14, 10), minutos=60)

        self.noite(14, 21, 0)

        self.assertEqual(self.notificacoes(), [])

    def test_quem_nao_tem_meta_diaria_nao_recebe_aviso(self):
        self.noite(14, 21, 0)  # sem MetaEstudo
        self.definir_metas(diaria=None, semanal=300)
        self.noite(14, 21, 30)

        self.assertEqual(self.notificacoes(), [])

    def test_antes_das_21h_nao_avisa(self):
        self.definir_metas(diaria=60)

        self.noite(14, 20, 59)

        self.assertEqual(self.notificacoes(), [])

    def test_rodar_varias_vezes_na_noite_gera_um_aviso_so(self):
        self.definir_metas(diaria=60)

        for minuto in (0, 15, 30, 45):
            self.noite(14, 21, minuto)
        self.noite(14, 23, 45)

        self.assertEqual(len(self.notificacoes("meta_diaria")), 1)

    def test_sessao_em_andamento_nao_recebe_aviso(self):
        self.definir_metas(diaria=60)
        self.sessao(utc(14, 21, 30), minutos=40, status=StatusSessao.em_andamento)

        self.noite(14, 21, 0)

        self.assertEqual(self.notificacoes(), [])

    def test_avisa_no_maximo_um_por_dia(self):
        self.definir_metas(diaria=60)

        self.noite(14, 23, 0)
        self.noite(15, 21, 0)

        self.assertEqual([n.chave for n in self.notificacoes()], [
            f"meta:diaria:{self.id_usuario}:2026-10-14",
            f"meta:diaria:{self.id_usuario}:2026-10-15",
        ])


class ViradaDoDiaTest(TesteAvisosMetas):
    def test_depois_da_meia_noite_ainda_nao_e_hora_de_avisar_o_dia_novo(self):
        self.definir_metas(diaria=60)
        self.noite(14, 23, 0)

        # 00h30 do dia 15 em Brasília = 03h30 UTC: dia novo, antes das 21h.
        self.noite(15, 0, 30)

        self.assertEqual(len(self.notificacoes()), 1)

    def test_sessao_das_23h50_conta_para_o_dia_e_a_das_00h10_para_o_seguinte(self):
        self.definir_metas(diaria=60)
        self.sessao(utc(14, 23, 50), minutos=60)   # dia 14 cumprido
        self.sessao(utc(15, 0, 10), minutos=50)    # 50 min no dia 15

        self.noite(14, 23, 55)
        self.noite(15, 21, 0)

        (aviso,) = self.notificacoes()
        self.assertEqual(aviso.chave, f"meta:diaria:{self.id_usuario}:2026-10-15")
        self.assertIn("10 min", aviso.corpo)


class ConvivenciaComSequenciaTest(TesteAvisosMetas):
    def test_sequencia_e_meta_pendentes_geram_dois_avisos_na_noite(self):
        self.definir_metas(diaria=60)
        self.sequencia_em_risco_no_dia(15, dias_seguidos=7)

        for hora in (19, 20, 21, 22, 23):
            self.noite(15, hora, 0)

        avisos = self.notificacoes()
        self.assertEqual([n.chave for n in avisos], [
            f"sequencia:{self.id_usuario}:2026-10-15:aviso",
            f"sequencia:{self.id_usuario}:2026-10-15:final",
        ])
        combinado, final = avisos
        self.assertIn("7", combinado.corpo)
        self.assertIn("60 min", combinado.corpo)   # a meta vai junto no aviso das 20h
        self.assertIn("60 min", final.corpo)       # e a última chance também cita a meta

    def test_so_sequencia_em_risco_mantem_o_comportamento_atual(self):
        self.sequencia_em_risco_no_dia(15)

        for hora in (20, 21, 22):
            self.noite(15, hora, 0)

        avisos = self.notificacoes()
        self.assertEqual(len(avisos), 2)
        self.assertEqual(self.notificacoes("meta_diaria"), [])
        self.assertNotIn("meta", avisos[1].corpo)

    def test_so_meta_pendente_gera_um_aviso_as_21h(self):
        self.definir_metas(diaria=60)

        for hora in (20, 21, 22, 23):
            self.noite(15, hora, 0)

        (aviso,) = self.notificacoes()
        self.assertEqual(aviso.tipo, "meta_diaria")
        self.assertEqual(aviso.agendado_para, utc(15, 21))

    def test_servidor_fora_ate_21h05_manda_so_o_aviso_combinado(self):
        self.definir_metas(diaria=60)
        self.sequencia_em_risco_no_dia(15)

        self.noite(15, 21, 5)

        (aviso,) = self.notificacoes()
        self.assertEqual(aviso.tipo, "sequencia_em_risco")
        self.assertIn("60 min", aviso.corpo)


class MetaSemanalTest(TesteAvisosMetas):
    def test_sabado_10h_longe_da_meta_avisa_uma_vez(self):
        self.definir_metas(semanal=300)
        self.sessao(utc(13, 10), minutos=100)

        self.semana(17, 10, 0)
        self.semana(17, 10, 15)
        self.semana(18, 9, 0)

        (aviso,) = self.notificacoes()
        self.assertEqual(aviso.tipo, "meta_semanal")
        self.assertEqual(aviso.chave, f"meta:semanal:{self.id_usuario}:2026-10-12")
        self.assertIn("100 de 300", aviso.corpo)
        self.assertIn("100 min por dia", aviso.corpo)  # faltam 200 em 2 dias (sábado e domingo)

    def test_com_metade_da_meta_nao_avisa(self):
        self.definir_metas(semanal=300)
        self.sessao(utc(13, 10), minutos=150)

        self.semana(17, 10, 0)

        self.assertEqual(self.notificacoes(), [])

    def test_fora_da_janela_do_fim_de_semana_nao_avisa(self):
        self.definir_metas(semanal=300)

        self.semana(16, 10, 0)   # sexta
        self.semana(17, 9, 45)   # sábado antes das 10h
        self.semana(18, 20, 0)   # domingo à noite

        self.assertEqual(self.notificacoes(), [])

    def test_servidor_fora_no_sabado_avisa_no_domingo(self):
        self.definir_metas(semanal=300)

        self.semana(18, 15, 0)

        (aviso,) = self.notificacoes()
        self.assertIn("300 min por dia", aviso.corpo)  # só resta o domingo

    def test_sem_meta_semanal_nao_avisa(self):
        self.definir_metas(diaria=60)

        self.semana(17, 10, 0)

        self.assertEqual(self.notificacoes(), [])

    def test_sessao_em_andamento_nao_recebe_aviso(self):
        self.definir_metas(semanal=300)
        self.sessao(utc(17, 11), minutos=30, status=StatusSessao.em_andamento)

        self.semana(17, 10, 30)

        self.assertEqual(self.notificacoes(), [])

    def test_aviso_da_semana_anterior_nao_bloqueia_o_desta(self):
        self.definir_metas(semanal=300)

        self.semana(17, 10, 0)
        self.semana(24, 10, 0)

        self.assertEqual([n.chave for n in self.notificacoes()], [
            f"meta:semanal:{self.id_usuario}:2026-10-12",
            f"meta:semanal:{self.id_usuario}:2026-10-19",
        ])


class ConsultarMetasChatTest(TesteAvisosMetas):
    def consultar(self, dia, hora):
        with relogio_brasilia(2026, 10, dia, hora, 0):
            return _fn_consultar_metas({}, {"id_usuario": self.id_usuario})

    def test_devolve_progresso_quanto_falta_e_ritmo_da_semana(self):
        self.definir_metas(diaria=60, semanal=300)
        self.sessao(utc(13, 10), minutos=50)
        self.sessao(utc(14, 9), minutos=20)

        resultado = self.consultar(14, 15)  # quarta: restam quarta a domingo (5 dias)

        self.assertEqual(resultado["hoje"], "quarta, 14/10")
        self.assertEqual(resultado["diaria"]["minutos_estudados"], 20)
        self.assertEqual(resultado["diaria"]["faltam_minutos"], 40)
        self.assertEqual(resultado["semanal"]["minutos_estudados"], 70)
        self.assertEqual(resultado["semanal"]["faltam_minutos"], 230)
        self.assertEqual(resultado["semanal"]["dias_restantes_semana"], 5)
        self.assertEqual(resultado["semanal"]["minutos_por_dia_para_cumprir"], 46)  # 230 / 5 = 46
        self.assertNotIn("observacao", resultado)

    def test_meta_cumprida_falta_zero(self):
        self.definir_metas(diaria=30)
        self.sessao(utc(14, 9), minutos=45)

        resultado = self.consultar(14, 15)

        self.assertEqual(resultado["diaria"]["faltam_minutos"], 0)
        self.assertIsNone(resultado["semanal"]["faltam_minutos"])

    def test_sem_metas_orienta_a_definir(self):
        resultado = self.consultar(14, 15)

        self.assertIsNone(resultado["diaria"]["meta_minutos"])
        self.assertIn("tela Início", resultado["observacao"])

    def test_consultar_metas_e_dica_de_estudo(self):
        self.assertEqual(_definir_intencao(["consultar_metas"]), IntencaoMensagem.dica_estudo)

    def test_instrucao_orienta_a_sugerir_sem_agendar(self):
        instrucao = _instrucao_sistema()

        self.assertIn("consultar_metas", instrucao)
        self.assertIn("NÃO cria, altera nem cancela sessões", instrucao)
        self.assertIn("aba Agenda", instrucao)
