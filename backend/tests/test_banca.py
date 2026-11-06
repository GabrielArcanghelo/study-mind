"""
Testes do estilo de banca e do formato das alternativas na geração de
questionários: validação, instrução enviada ao Gemini, filtragem das questões,
persistência, listagens e repasse pelo chat (function calling).

O Gemini é simulado: nenhum teste faz chamada de rede.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_banca -v
"""

from unittest.mock import patch

from app.extensions import db
from app.models import ConversaIA, Questionario, QuestaoQuestionario, OrigemQuestionario
from app.services import chat_service, gemini_service
from app.utils.banca import (
    MENSAGEM_BANCA_COM_ANO, filtrar_questoes_validas, instrucao_de_formato, validar_estilo,
)

from tests.base import TesteComBanco


def questao(alternativas, correta, enunciado="P?"):
    return {"enunciado": enunciado, "alternativas": alternativas, "alternativa_correta": correta, "explicacao": "E"}


QUATRO = [questao(["A", "B", "C", "D"], "A")]
CINCO = [questao(["A", "B", "C", "D", "E"], "E")]
CERTO_ERRADO = [questao(["Certo", "Errado"], "Errado")]


class ValidarEstiloTest(TesteComBanco):
    def test_sem_banca_e_generico_e_ignora_o_formato(self):
        for banca in [None, "", "   "]:
            for formato in [None, "cinco", "certo_errado"]:
                with self.subTest(banca=banca, formato=formato):
                    self.assertEqual(validar_estilo(banca, formato), (None, "quatro", None))

    def test_bancas_conhecidas_tem_nome_e_formato_proprios(self):
        casos = {
            "cebraspe": ("Cebraspe", "certo_errado"),
            "CESPE": ("Cebraspe", "certo_errado"),
            " fgv ": ("FGV", "cinco"),
            "FCC": ("FCC", "cinco"),
            "Vunesp": ("Vunesp", "cinco"),
            "cesgranrio": ("Cesgranrio", "cinco"),
            "INEP (ENEM)": ("INEP (ENEM)", "cinco"),
            "enem": ("INEP (ENEM)", "cinco"),
        }
        for banca, (nome, formato) in casos.items():
            with self.subTest(banca=banca):
                # O formato enviado é ignorado: a banca conhecida manda.
                self.assertEqual(validar_estilo(banca, "quatro"), (nome, formato, None))

    def test_outra_banca_usa_o_formato_enviado_ou_cinco(self):
        self.assertEqual(validar_estilo("IBFC", None), ("IBFC", "cinco", None))
        self.assertEqual(validar_estilo("IBFC", "quatro"), ("IBFC", "quatro", None))
        self.assertEqual(validar_estilo("  Instituto   AOCP ", "certo_errado"), ("Instituto AOCP", "certo_errado", None))

    def test_recusa_ano(self):
        for banca in ["FGV 2019", "IBFC2023", "Cebraspe - 2024"]:
            with self.subTest(banca=banca):
                self.assertEqual(validar_estilo(banca, None), (None, None, MENSAGEM_BANCA_COM_ANO))

    def test_limite_de_100_caracteres(self):
        self.assertIsNone(validar_estilo("x" * 100, None)[2])
        self.assertIn("100", validar_estilo("x" * 101, None)[2])

    def test_recusa_tipos_e_formatos_invalidos(self):
        for banca, formato in [(1, None), (["FGV"], None), ("IBFC", "seis"), (None, "Cinco"), ("IBFC", 5)]:
            with self.subTest(banca=banca, formato=formato):
                banca_ok, formato_ok, erro = validar_estilo(banca, formato)
                self.assertIsNone(banca_ok)
                self.assertIsNone(formato_ok)
                self.assertTrue(erro)


class FiltrarQuestoesTest(TesteComBanco):
    def test_aceita_o_numero_certo_de_alternativas(self):
        self.assertEqual(len(filtrar_questoes_validas(QUATRO, "quatro")), 1)
        self.assertEqual(len(filtrar_questoes_validas(CINCO, "cinco")), 1)
        self.assertEqual(len(filtrar_questoes_validas(CERTO_ERRADO, "certo_errado")), 1)

    def test_descarta_numero_errado_de_alternativas(self):
        self.assertEqual(filtrar_questoes_validas(CINCO, "quatro"), [])
        self.assertEqual(filtrar_questoes_validas(QUATRO, "cinco"), [])
        self.assertEqual(filtrar_questoes_validas(QUATRO, "certo_errado"), [])

    def test_descarta_correta_fora_da_lista_e_itens_mal_formados(self):
        ruins = [
            questao(["A", "B", "C", "D"], "Z"),
            questao(["A", "A", "C", "D"], "A"),
            questao(["A", "", "C", "D"], "A"),
            questao(["A", "B", "C", 4], "A"),
            questao(["A", "B", "C", "D"], "A", enunciado="  "),
            questao("ABCD", "A"),
            "texto solto",
            None,
        ]
        self.assertEqual(filtrar_questoes_validas(ruins, "quatro"), [])
        self.assertEqual(filtrar_questoes_validas({"nao": "lista"}, "quatro"), [])

    def test_certo_errado_padroniza_a_grafia(self):
        itens = [questao(["certo", "ERRADO"], "errado")]
        validos = filtrar_questoes_validas(itens, "certo_errado")
        self.assertEqual(validos[0]["alternativas"], ["Certo", "Errado"])
        self.assertEqual(validos[0]["alternativa_correta"], "Errado")

    def test_certo_errado_recusa_outras_opcoes(self):
        self.assertEqual(filtrar_questoes_validas([questao(["Verdadeiro", "Falso"], "Falso")], "certo_errado"), [])


class InstrucaoEnviadaAoGeminiTest(TesteComBanco):
    def prompt(self, **kwargs):
        with patch.object(gemini_service, "_chamar_gemini", return_value=[]) as chamada:
            gemini_service.gerar_questionario("Crase", None, 3, "medio", **kwargs)
        return chamada.call_args.args[0]

    def test_generico_nao_fala_de_banca(self):
        prompt = self.prompt()
        self.assertNotIn("banca", prompt)
        self.assertIn(instrucao_de_formato("quatro"), prompt)
        self.assertIn("de múltipla escolha", prompt)

    def test_com_banca_inclui_o_estilo_entre_aspas_e_o_formato(self):
        prompt = self.prompt(banca="FGV", formato="cinco")
        self.assertIn('banca "FGV"', prompt)
        self.assertIn("exatamente 5 alternativas", prompt)
        self.assertIn('"...", "...", "...", "...", "..."', prompt)

    def test_certo_errado(self):
        prompt = self.prompt(banca="Cebraspe", formato="certo_errado")
        self.assertIn(instrucao_de_formato("certo_errado"), prompt)
        self.assertIn('["Certo", "Errado"]', prompt)
        self.assertNotIn("de múltipla escolha", prompt)


class RotaDeGeracaoTest(TesteComBanco):
    def setUp(self):
        super().setUp()
        _, self.headers = self.criar_usuario_logado()
        self.id_materia, self.id_assunto = self.criar_materia_e_assunto(self.headers)
        self.url = f"/materias/{self.id_materia}/assuntos/{self.id_assunto}/questionarios"

    def gerar(self, corpo, retorno):
        with patch("app.routes.questionarios.gerar_questionario", return_value=retorno) as servico:
            resposta = self.cliente.post(f"{self.url}/gerar", json={"quantidade": 1, **corpo}, headers=self.headers)
        return resposta, servico

    def test_sem_banca_continua_generico(self):
        resposta, servico = self.gerar({}, QUATRO)
        self.assertEqual(resposta.status_code, 201)
        self.assertEqual(servico.call_args.kwargs, {"banca": None, "formato": "quatro"})
        self.assertIsNone(resposta.get_json()["banca"])
        self.assertEqual(len(resposta.get_json()["questoes"]), 1)

    def test_banca_vazia_e_generica(self):
        resposta, servico = self.gerar({"banca": "  ", "formato_alternativas": "cinco"}, QUATRO)
        self.assertEqual(resposta.status_code, 201)
        self.assertEqual(servico.call_args.kwargs, {"banca": None, "formato": "quatro"})

    def test_cebraspe_salva_certo_errado_e_aparece_nas_listagens(self):
        resposta, servico = self.gerar({"banca": "cespe"}, CERTO_ERRADO)
        self.assertEqual(resposta.status_code, 201)
        self.assertEqual(servico.call_args.kwargs, {"banca": "Cebraspe", "formato": "certo_errado"})
        corpo = resposta.get_json()
        self.assertEqual(corpo["banca"], "Cebraspe")
        self.assertEqual(corpo["questoes"][0]["alternativas"], ["Certo", "Errado"])
        self.assertEqual(db.session.get(Questionario, corpo["id"]).banca, "Cebraspe")

        listados = self.cliente.get(self.url, headers=self.headers).get_json()
        self.assertEqual(listados[0]["banca"], "Cebraspe")
        detalhe = self.cliente.get(f"/questionarios/{corpo['id']}", headers=self.headers).get_json()
        self.assertEqual(detalhe["banca"], "Cebraspe")

    def test_outra_banca_com_formato_escolhido(self):
        resposta, servico = self.gerar({"banca": "IBFC", "formato_alternativas": "quatro"}, QUATRO)
        self.assertEqual(resposta.status_code, 201)
        self.assertEqual(servico.call_args.kwargs, {"banca": "IBFC", "formato": "quatro"})

    def test_questoes_fora_do_formato_sao_descartadas(self):
        resposta, _ = self.gerar({"banca": "FGV"}, QUATRO + CINCO)
        self.assertEqual(len(resposta.get_json()["questoes"]), 1)
        self.assertEqual(len(resposta.get_json()["questoes"][0]["alternativas"]), 5)

    def test_invalidos_dao_400_sem_chamar_a_ia(self):
        for corpo in [{"banca": "FGV 2019"}, {"banca": "x" * 101}, {"banca": 3}, {"formato_alternativas": "seis"}]:
            with self.subTest(corpo=corpo):
                resposta, servico = self.gerar(corpo, QUATRO)
                self.assertEqual(resposta.status_code, 400)
                self.assertEqual(list(resposta.get_json()), ["erro"])
                servico.assert_not_called()
        self.assertEqual(Questionario.query.count(), 0)

    def test_certo_errado_e_corrigido_como_os_outros(self):
        resposta, _ = self.gerar({"banca": "Cebraspe"}, CERTO_ERRADO)
        corpo = resposta.get_json()
        id_questao = corpo["questoes"][0]["id"]
        correcao = self.cliente.post(
            f"/questionarios/{corpo['id']}/responder",
            json={"respostas": [{"id_questao": id_questao, "alternativa_selecionada": "Errado"}]},
            headers=self.headers,
        ).get_json()
        self.assertEqual(correcao["acertos"], 1)
        self.assertEqual(correcao["pontuacao"], 100)

    def test_alternativa_longa_e_salva_inteira(self):
        longa = "Alternativa longa no estilo FCC. " * 20  # mais de 255 caracteres
        alternativas = [longa + letra for letra in "ABCDE"]
        resposta, _ = self.gerar({"banca": "FCC"}, [questao(alternativas, alternativas[2])])
        self.assertEqual(resposta.status_code, 201)
        corpo = resposta.get_json()
        id_questao = corpo["questoes"][0]["id"]
        self.assertEqual(db.session.get(QuestaoQuestionario, id_questao).alternativa_correta, alternativas[2])
        correcao = self.cliente.post(
            f"/questionarios/{corpo['id']}/responder",
            json={"respostas": [{"id_questao": id_questao, "alternativa_selecionada": alternativas[2]}]},
            headers=self.headers,
        ).get_json()
        self.assertEqual(correcao["acertos"], 1)


class ChatTest(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_usuario, self.headers = self.criar_usuario_logado()
        _, id_assunto = self.criar_materia_e_assunto(self.headers)
        conversa = ConversaIA(id_usuario=self.id_usuario, titulo="t", id_assunto=id_assunto)
        db.session.add(conversa)
        db.session.commit()
        self.ctx = {"id_usuario": self.id_usuario, "conversa": conversa, "flashcards_criados": 0}

    def executar(self, args, retorno):
        with patch.object(chat_service, "gerar_questionario", return_value=retorno) as servico:
            resultado = chat_service._executar_funcao("gerar_questionario", {"tema": "Crase", **args}, self.ctx)
        return resultado, servico

    def test_declaracao_aceita_banca_e_formato_opcionais(self):
        declaracao = next(d for d in chat_service.DECLARACOES_FUNCOES if d["name"] == "gerar_questionario")
        propriedades = declaracao["parameters"]["properties"]
        self.assertEqual(propriedades["banca"]["type"], "string")
        self.assertEqual(propriedades["formato_alternativas"]["enum"], ["quatro", "cinco", "certo_errado"])
        self.assertEqual(declaracao["parameters"]["required"], ["tema"])

    def test_sem_banca_continua_generico(self):
        resultado, servico = self.executar({}, QUATRO)
        self.assertEqual(servico.call_args.kwargs, {"banca": None, "formato": "quatro"})
        self.assertIsNone(resultado["banca"])

    def test_banca_e_repassada_e_salva(self):
        resultado, servico = self.executar({"banca": "Cebraspe"}, CERTO_ERRADO)
        self.assertEqual(servico.call_args.kwargs, {"banca": "Cebraspe", "formato": "certo_errado"})
        self.assertEqual(resultado["banca"], "Cebraspe")
        self.assertTrue(resultado["salvo"])
        questionario = db.session.get(Questionario, resultado["id_questionario"])
        self.assertEqual(questionario.banca, "Cebraspe")
        self.assertEqual(questionario.origem, OrigemQuestionario.ia)

    def test_banca_com_ano_devolve_erro_sem_gerar(self):
        resultado, servico = self.executar({"banca": "FGV 2019"}, QUATRO)
        self.assertEqual(resultado, {"erro": MENSAGEM_BANCA_COM_ANO})
        servico.assert_not_called()

    def test_nada_valido_no_formato_devolve_erro(self):
        resultado, _ = self.executar({"banca": "FGV"}, QUATRO)
        self.assertIn("erro", resultado)
