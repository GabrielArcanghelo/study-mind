"""
Testes do nível de dificuldade (Bloco 15) na geração de flashcards e questionários:
validação, padrão "medio", instrução enviada ao Gemini, persistência, listagens
(registros antigos com null) e repasse pelo chat (function calling).

O Gemini é simulado: nenhum teste faz chamada de rede.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_dificuldade -v
"""

from datetime import date
from unittest.mock import patch

from app.extensions import db
from app.models import ConversaIA, Flashcard, Questionario, OrigemQuestionario
from app.services import chat_service, gemini_service
from app.utils.dificuldade import DESCRICAO_BLOOM, validar_dificuldade

from tests.base import TesteComBanco

QUESTOES = [{"enunciado": "P?", "alternativas": ["A", "B", "C", "D"],
             "alternativa_correta": "A", "explicacao": "E"}]
CARTOES = [{"pergunta": "P?", "resposta": "R"}]


class ValidacaoTest(TesteComBanco):
    def test_aceita_os_tres_niveis(self):
        for nivel in ["facil", "medio", "dificil"]:
            self.assertEqual(validar_dificuldade(nivel), (nivel, None))

    def test_ausente_vira_medio(self):
        self.assertEqual(validar_dificuldade(None), ("medio", None))

    def test_recusa_valores_invalidos(self):
        for valor in ["", "Facil", "difícil", "extremo", 1, True, ["facil"], {}]:
            with self.subTest(valor=valor):
                nivel, erro = validar_dificuldade(valor)
                self.assertIsNone(nivel)
                self.assertIn("dificuldade", erro)


class InstrucaoEnviadaAoGeminiTest(TesteComBanco):
    def prompt_de(self, funcao, nivel, retorno):
        with patch.object(gemini_service, "_chamar_gemini", return_value=retorno) as chamada:
            if nivel is None:
                funcao("Frações", None, 3)
            else:
                funcao("Frações", None, 3, nivel)
        return chamada.call_args.args[0]

    def test_prompt_contem_a_descricao_do_nivel(self):
        for nivel, descricao in DESCRICAO_BLOOM.items():
            with self.subTest(nivel=nivel):
                self.assertIn(descricao, self.prompt_de(gemini_service.gerar_flashcards, nivel, CARTOES))
                self.assertIn(descricao, self.prompt_de(gemini_service.gerar_questionario, nivel, QUESTOES))

    def test_sem_nivel_usa_medio(self):
        self.assertIn(DESCRICAO_BLOOM["medio"], self.prompt_de(gemini_service.gerar_flashcards, None, CARTOES))
        self.assertIn(DESCRICAO_BLOOM["medio"], self.prompt_de(gemini_service.gerar_questionario, None, QUESTOES))


class RotasDeGeracaoTest(TesteComBanco):
    def setUp(self):
        super().setUp()
        _, self.headers = self.criar_usuario_logado()
        self.id_materia, self.id_assunto = self.criar_materia_e_assunto(self.headers)
        base = f"/materias/{self.id_materia}/assuntos/{self.id_assunto}"
        # tipo: (url da coleção, função a simular, retorno simulado, model)
        self.rotas = {
            "flashcards": (f"{base}/flashcards", "app.routes.flashcards.gerar_flashcards", CARTOES, Flashcard),
            "questionarios": (f"{base}/questionarios", "app.routes.questionarios.gerar_questionario",
                              QUESTOES, Questionario),
        }

    def gerar(self, tipo, corpo):
        url, alvo, retorno, _ = self.rotas[tipo]
        with patch(alvo, return_value=retorno) as servico:
            resposta = self.cliente.post(f"{url}/gerar", json=corpo, headers=self.headers)
        return resposta, servico

    def test_invalida_da_400_sem_chamar_a_ia(self):
        for tipo, (_, _, _, modelo) in self.rotas.items():
            for valor in ["extremo", "FACIL", 2, ["facil"]]:
                with self.subTest(tipo=tipo, valor=valor):
                    resposta, servico = self.gerar(tipo, {"quantidade": 1, "dificuldade": valor})
                    self.assertEqual(resposta.status_code, 400)
                    self.assertEqual(list(resposta.get_json()), ["erro"])
                    servico.assert_not_called()
                    self.assertEqual(modelo.query.count(), 0)

    def test_padrao_medio_repassado_e_salvo(self):
        for tipo, (_, _, _, modelo) in self.rotas.items():
            with self.subTest(tipo=tipo):
                resposta, servico = self.gerar(tipo, {"quantidade": 1})
                self.assertEqual(resposta.status_code, 201)
                self.assertEqual(servico.call_args.args[3], "medio")
                self.assertEqual(modelo.query.order_by(modelo.id.desc()).first().dificuldade, "medio")

    def test_nivel_escolhido_e_repassado_salvo_e_listado(self):
        for tipo, (url, _, _, modelo) in self.rotas.items():
            with self.subTest(tipo=tipo):
                resposta, servico = self.gerar(tipo, {"quantidade": 1, "dificuldade": "dificil"})
                self.assertEqual(resposta.status_code, 201)
                self.assertEqual(servico.call_args.args[3], "dificil")
                corpo = resposta.get_json()
                criado = corpo if tipo == "questionarios" else corpo[0]
                self.assertEqual(criado["dificuldade"], "dificil")
                self.assertEqual(db.session.get(modelo, criado["id"]).dificuldade, "dificil")
                listados = self.cliente.get(url, headers=self.headers).get_json()
                self.assertIn("dificil", [i["dificuldade"] for i in listados])

    def test_registros_antigos_aparecem_como_nulo(self):
        db.session.add_all([
            Flashcard(id_assunto=self.id_assunto, pergunta="p", resposta="r", proxima_revisao=date.today()),
            Questionario(id_assunto=self.id_assunto, origem=OrigemQuestionario.ia),
        ])
        db.session.commit()
        url_f = self.rotas["flashcards"][0]
        url_q = self.rotas["questionarios"][0]
        self.assertIsNone(self.cliente.get(url_f, headers=self.headers).get_json()[0]["dificuldade"])
        listados = self.cliente.get(url_q, headers=self.headers).get_json()
        self.assertIsNone(listados[0]["dificuldade"])
        detalhe = self.cliente.get(f"/questionarios/{listados[0]['id']}", headers=self.headers).get_json()
        self.assertIsNone(detalhe["dificuldade"])


class ChatTest(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_usuario, self.headers = self.criar_usuario_logado()
        _, id_assunto = self.criar_materia_e_assunto(self.headers)
        conversa = ConversaIA(id_usuario=self.id_usuario, titulo="t", id_assunto=id_assunto)
        db.session.add(conversa)
        db.session.commit()
        self.ctx = {"id_usuario": self.id_usuario, "conversa": conversa, "flashcards_criados": 0}

    def test_declaracoes_aceitam_dificuldade(self):
        for declaracao in chat_service.DECLARACOES_FUNCOES:
            if declaracao["name"] in ("gerar_questionario", "gerar_flashcards"):
                prop = declaracao["parameters"]["properties"]["dificuldade"]
                self.assertEqual(prop["enum"], ["facil", "medio", "dificil"])
                self.assertNotIn("dificuldade", declaracao["parameters"]["required"])

    def test_questionario_repassa_e_salva_o_nivel(self):
        with patch.object(chat_service, "gerar_questionario", return_value=QUESTOES) as servico:
            resultado = chat_service._executar_funcao(
                "gerar_questionario", {"tema": "Frações", "quantidade": 5, "dificuldade": "dificil"}, self.ctx)
        self.assertEqual(servico.call_args.args[3], "dificil")
        self.assertEqual(resultado["dificuldade"], "dificil")
        self.assertEqual(db.session.get(Questionario, resultado["id_questionario"]).dificuldade, "dificil")

    def test_flashcards_repassam_e_salvam_o_nivel(self):
        with patch.object(chat_service, "gerar_flashcards", return_value=CARTOES) as servico:
            chat_service._executar_funcao("gerar_flashcards", {"tema": "Frações", "dificuldade": "facil"}, self.ctx)
        db.session.commit()
        self.assertEqual(servico.call_args.args[3], "facil")
        self.assertEqual(Flashcard.query.one().dificuldade, "facil")

    def test_sem_nivel_o_chat_usa_medio(self):
        with patch.object(chat_service, "gerar_questionario", return_value=QUESTOES) as servico:
            chat_service._executar_funcao("gerar_questionario", {"tema": "Frações"}, self.ctx)
        self.assertEqual(servico.call_args.args[3], "medio")

    def test_nivel_invalido_devolve_erro_sem_gerar(self):
        for nome in ["gerar_questionario", "gerar_flashcards"]:
            with self.subTest(nome=nome), patch.object(chat_service, nome) as servico:
                resultado = chat_service._executar_funcao(
                    nome, {"tema": "Frações", "dificuldade": "extremo"}, self.ctx)
                self.assertIn("dificuldade", resultado["erro"])
                servico.assert_not_called()
