"""
Testes da listagem de notificações (B5) e da marcação como lidas (B6).

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_notificacoes -v
"""

from datetime import datetime
from unittest.mock import patch

from app.extensions import db
from app.models import Notificacao, SessaoEstudo, StatusNotificacao, StatusSessao, TipoSessao

from tests.base import TesteComBanco, termina_em_z

AGORA = datetime(2026, 10, 14, 15, 30, 0)
ANTES = datetime(2026, 10, 14, 12, 0, 0)


class TesteNotificacoes(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_ana, self.headers_ana = self.criar_usuario_logado("ana@teste.com")
        self.id_bia, self.headers_bia = self.criar_usuario_logado("bia@teste.com")

    def criar_notificacao(self, id_usuario, titulo="Teste", id_sessao=None, lida_em=None,
                          status=StatusNotificacao.enviada):
        notificacao = Notificacao(
            id_usuario=id_usuario,
            id_sessao_estudo=id_sessao,
            tipo="lembrete",
            titulo=titulo,
            corpo="corpo",
            agendado_para=ANTES,
            enviado_em=ANTES if status == StatusNotificacao.enviada else None,
            lida_em=lida_em,
            status=status,
        )
        db.session.add(notificacao)
        db.session.commit()
        return notificacao.id

    def criar_sessao(self, id_usuario):
        sessao = SessaoEstudo(
            id_usuario=id_usuario,
            titulo="Revisar frações",
            tipo_sessao=TipoSessao.livre,
            inicio_previsto=AGORA,
            fim_previsto=AGORA.replace(hour=16),
            status=StatusSessao.pendente,
        )
        db.session.add(sessao)
        db.session.commit()
        return sessao.id

    def listar(self, headers):
        resposta = self.cliente.get("/notificacoes", headers=headers)
        self.assertEqual(resposta.status_code, 200)
        return resposta.get_json()

    def marcar(self, headers, corpo):
        return self.cliente.post("/notificacoes/lidas", json=corpo, headers=headers)

    def lida_em_no_banco(self, id_notificacao):
        db.session.expire_all()
        return db.session.get(Notificacao, id_notificacao).lida_em


class ListagemTest(TesteNotificacoes):
    def test_devolve_sessao_agendamento_e_lida(self):
        id_sessao = self.criar_sessao(self.id_ana)
        self.criar_notificacao(self.id_ana, "Com sessão", id_sessao=id_sessao)
        self.criar_notificacao(self.id_ana, "Sem sessão", lida_em=ANTES)

        itens = {n["titulo"]: n for n in self.listar(self.headers_ana)}

        com = itens["Com sessão"]
        self.assertEqual(com["id_sessao_estudo"], id_sessao)
        self.assertTrue(termina_em_z(com["agendado_para"]))
        self.assertEqual(com["agendado_para"], "2026-10-14T12:00:00Z")
        self.assertIs(com["lida"], False)
        self.assertIsNone(com["lida_em"])

        sem = itens["Sem sessão"]
        self.assertIsNone(sem["id_sessao_estudo"])
        self.assertIs(sem["lida"], True)
        self.assertEqual(sem["lida_em"], "2026-10-14T12:00:00Z")

    def test_nao_enviada_tem_agendamento_mas_nao_horario_de_envio(self):
        self.criar_notificacao(self.id_ana, status=StatusNotificacao.falhou)

        (item,) = self.listar(self.headers_ana)

        self.assertIsNone(item["enviado_em"])
        self.assertTrue(termina_em_z(item["agendado_para"]))

    def test_so_lista_as_do_proprio_aluno(self):
        self.criar_notificacao(self.id_bia, "Da Bia")
        self.assertEqual(self.listar(self.headers_ana), [])


class MarcarComoLidasTest(TesteNotificacoes):
    def test_marca_so_as_listadas_com_o_relogio_do_sistema(self):
        a = self.criar_notificacao(self.id_ana, "A")
        b = self.criar_notificacao(self.id_ana, "B")
        c = self.criar_notificacao(self.id_ana, "C")

        with patch("app.routes.notificacoes.agora_utc", return_value=AGORA):
            resposta = self.marcar(self.headers_ana, {"ids": [a, b]})

        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(resposta.get_json(), {"marcadas": 2})
        self.assertEqual(self.lida_em_no_banco(a), AGORA)
        self.assertEqual(self.lida_em_no_banco(b), AGORA)
        self.assertIsNone(self.lida_em_no_banco(c))

    def test_notificacao_posterior_ao_carregamento_continua_nao_lida(self):
        # O app carregou [a]; depois chegou [b]. Marcar o que o app exibiu
        # ([a]) não pode marcar [b].
        a = self.criar_notificacao(self.id_ana, "Exibida")
        b = self.criar_notificacao(self.id_ana, "Chegou depois")

        self.marcar(self.headers_ana, {"ids": [a]})

        itens = {n["id"]: n for n in self.listar(self.headers_ana)}
        self.assertIs(itens[a]["lida"], True)
        self.assertIs(itens[b]["lida"], False)

    def test_nao_marca_notificacao_de_outro_aluno(self):
        da_bia = self.criar_notificacao(self.id_bia, "Da Bia")

        resposta = self.marcar(self.headers_ana, {"ids": [da_bia]})

        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(resposta.get_json(), {"marcadas": 0})
        self.assertIsNone(self.lida_em_no_banco(da_bia))

    def test_ids_inexistentes_sao_ignorados(self):
        resposta = self.marcar(self.headers_ana, {"ids": [9999]})
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(resposta.get_json(), {"marcadas": 0})

    def test_idempotente_e_preserva_o_horario_original(self):
        a = self.criar_notificacao(self.id_ana)

        with patch("app.routes.notificacoes.agora_utc", return_value=ANTES):
            primeira = self.marcar(self.headers_ana, {"ids": [a]})
        with patch("app.routes.notificacoes.agora_utc", return_value=AGORA):
            segunda = self.marcar(self.headers_ana, {"ids": [a]})

        self.assertEqual(primeira.get_json(), {"marcadas": 1})
        self.assertEqual(segunda.get_json(), {"marcadas": 0})
        self.assertEqual(self.lida_em_no_banco(a), ANTES)

    def test_ids_obrigatorio_nao_existe_modo_todas(self):
        a = self.criar_notificacao(self.id_ana)

        for corpo in ({}, {"ids": []}, {"ids": None}, {"todas": True}):
            with self.subTest(corpo=corpo):
                resposta = self.marcar(self.headers_ana, corpo)
                self.assertEqual(resposta.status_code, 400)
                self.assertIn("erro", resposta.get_json())

        self.assertIsNone(self.lida_em_no_banco(a))

    def test_ids_com_tipos_invalidos(self):
        for ids in ("1", [1, "2"], [1.5], [True], [None], {"a": 1}):
            with self.subTest(ids=ids):
                resposta = self.marcar(self.headers_ana, {"ids": ids})
                self.assertEqual(resposta.status_code, 400)

    def test_limita_a_quantidade_de_ids(self):
        resposta = self.marcar(self.headers_ana, {"ids": list(range(1, 102))})
        self.assertEqual(resposta.status_code, 400)

    def test_exige_autenticacao(self):
        resposta = self.cliente.post("/notificacoes/lidas", json={"ids": [1]})
        self.assertEqual(resposta.status_code, 401)
        self.assertIn("erro", resposta.get_json())


class TesteNotificacaoDeTeste(TesteComBanco):
    """POST /notificacoes/teste só existe em desenvolvimento (modo debug)."""

    def setUp(self):
        super().setUp()
        self.id_ana, self.headers_ana = self.criar_usuario_logado("ana@teste.com")

    def test_fora_do_debug_responde_404_e_nao_cria_notificacao(self):
        self.app.debug = False
        resposta = self.cliente.post("/notificacoes/teste", headers=self.headers_ana)
        self.assertEqual(resposta.status_code, 404)
        self.assertIn("erro", resposta.get_json())
        self.assertEqual(Notificacao.query.count(), 0)

    def test_em_debug_cria_a_notificacao_de_teste(self):
        self.app.debug = True
        resposta = self.cliente.post("/notificacoes/teste", headers=self.headers_ana)
        self.assertEqual(resposta.status_code, 201)
        notificacao = Notificacao.query.one()
        self.assertEqual(notificacao.id_usuario, self.id_ana)
        self.assertEqual(notificacao.tipo, "teste")
