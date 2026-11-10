"""
Testes do Bloco 17 (PDF → assuntos).

O Gemini nunca é chamado: a função sugerir_assuntos_de_pdf é simulada na rota.
Os PDFs são criados em memória com o pypdf (página em branco), então nenhum
arquivo de teste precisa existir no disco.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_pdf_assuntos -v
"""

import unittest
from contextlib import closing
from io import BytesIO
from unittest.mock import MagicMock, patch

from flask import request
from flask.testing import EnvironBuilder
from pypdf import PdfWriter

from app.config import TAMANHO_MAXIMO_PDF
from app.extensions import db
from app.models import Assunto, UsoIA
from app.services import gemini_service
from app.services.gemini_service import ErroGeracaoIA
from app.services.pdf_assuntos_service import (
    ERRO_GRANDE, ERRO_ILEGIVEL, ERRO_NAO_PDF, ERRO_SENHA, ERRO_VAZIO,
    LIMITE_DESCRICAO_SUGERIDA, MAXIMO_SUGESTOES,
    normalizar_nome, validar_pdf, validar_resposta_ia,
)
from app.services.uso_ia_service import uso_de_hoje
from app.utils.validacao import LIMITE_NOME_ASSUNTO

from tests.base import TesteComBanco

GEMINI = "app.routes.assuntos.sugerir_assuntos_de_pdf"
MENSAGEM_502 = "A IA está indisponível no momento. Tente novamente em instantes."


def pdf_valido(senha=None):
    escritor = PdfWriter()
    escritor.add_blank_page(width=200, height=200)
    if senha is not None:
        escritor.encrypt(senha)
    saida = BytesIO()
    escritor.write(saida)
    return saida.getvalue()


def resposta_ia(*nomes):
    """Simula o retorno de sugerir_assuntos_de_pdf: (JSON da IA, tokens)."""
    return {"assuntos": [{"nome": n, "descricao": f"Sobre {n}."} for n in nomes]}, 123


# ---------------------------------------------------------------------------
# Regras puras (sem HTTP)
# ---------------------------------------------------------------------------

class ValidarPdfTest(unittest.TestCase):
    def test_pdf_valido_passa(self):
        self.assertIsNone(validar_pdf(pdf_valido()))

    def test_vazio(self):
        self.assertEqual(validar_pdf(b""), ERRO_VAZIO)

    def test_conteudo_falso_e_recusado(self):
        # Um .txt ou .png renomeado para .pdf: a extensão não importa, só o conteúdo.
        self.assertEqual(validar_pdf(b"isto nao e um pdf"), ERRO_NAO_PDF)
        self.assertEqual(validar_pdf(b"\x89PNG\r\n\x1a\n" + b"0" * 100), ERRO_NAO_PDF)

    def test_maior_que_10_mb(self):
        self.assertEqual(validar_pdf(b"%PDF-" + b"0" * TAMANHO_MAXIMO_PDF), ERRO_GRANDE)

    def test_protegido_por_senha(self):
        self.assertEqual(validar_pdf(pdf_valido(senha="segredo")), ERRO_SENHA)

    def test_restricao_sem_senha_de_abertura_e_aceita(self):
        # Senha de usuário vazia: abre normalmente, só tem restrições de uso.
        self.assertIsNone(validar_pdf(pdf_valido(senha="")))

    def test_corrompido(self):
        self.assertEqual(validar_pdf(b"%PDF-1.7\n" + b"lixo sem estrutura " * 50), ERRO_ILEGIVEL)


class NormalizarNomeTest(unittest.TestCase):
    def test_ignora_maiusculas_acentos_e_espacos(self):
        self.assertEqual(normalizar_nome("  Frações  "), normalizar_nome("fracoes"))
        self.assertEqual(normalizar_nome("Revolução   Francesa"), "revolucao francesa")
        self.assertNotEqual(normalizar_nome("Frações"), normalizar_nome("Funções"))


class ValidarRespostaIaTest(unittest.TestCase):
    def test_formato_errado_e_falha_da_ia(self):
        for dados in (None, [], "texto", {"outra": []}, {"assuntos": "x"}):
            with self.subTest(dados=dados), self.assertRaises(ErroGeracaoIA):
                validar_resposta_ia(dados)

    def test_mais_de_30_itens_e_falha_da_ia(self):
        dados = {"assuntos": [{"nome": f"A{i}", "descricao": ""} for i in range(MAXIMO_SUGESTOES + 1)]}
        with self.assertRaises(ErroGeracaoIA):
            validar_resposta_ia(dados)

    def test_exatamente_30_itens_passa(self):
        dados = {"assuntos": [{"nome": f"A{i}", "descricao": ""} for i in range(MAXIMO_SUGESTOES)]}
        self.assertEqual(len(validar_resposta_ia(dados)), MAXIMO_SUGESTOES)

    def test_descarta_itens_ruins_e_mantem_os_bons(self):
        dados = {"assuntos": [
            {"nome": "  Frações  ", "descricao": " Partes de um todo. "},
            {"nome": "", "descricao": "sem nome"},
            {"nome": "   ", "descricao": "só espaços"},
            {"nome": None},
            {"nome": 42},
            "não é objeto",
            {"nome": "a" * (LIMITE_NOME_ASSUNTO + 1), "descricao": "nome longo"},
            {"nome": "Descrição longa", "descricao": "d" * (LIMITE_DESCRICAO_SUGERIDA + 1)},
            {"nome": "Sem descrição", "descricao": ""},
            {"nome": "frações", "descricao": "repetido dentro da resposta"},
        ]}
        self.assertEqual(validar_resposta_ia(dados), [
            {"nome": "Frações", "descricao": "Partes de um todo."},
            {"nome": "Sem descrição", "descricao": None},
        ])


class OrcamentoPdfTest(unittest.TestCase):
    """A leitura do PDF divide os 100 s do orçamento entre as tentativas."""

    def test_tentativas_cabem_no_orcamento(self):
        relogio = {"agora": 0.0}

        def post(url, headers=None, json=None, timeout=None):
            conexao, leitura = timeout
            relogio["agora"] += conexao + leitura  # pior caso: usa o timeout inteiro
            resposta = MagicMock()
            resposta.status_code = 503  # instável: força a retentativa
            return resposta

        def sleep(segundos):
            relogio["agora"] += segundos

        app = MagicMock()
        app.config = {"GEMINI_API_KEY": "x", "GEMINI_MODEL": "m"}
        with patch("app.services.gemini_service.current_app", app), \
                patch("app.services.gemini_service.requests.post", post), \
                patch("app.services.gemini_service.time.monotonic", lambda: relogio["agora"]), \
                patch("app.services.gemini_service.time.sleep", sleep):
            with self.assertRaises(ErroGeracaoIA):
                gemini_service.sugerir_assuntos_de_pdf(pdf_valido(), "Matemática", 30, 150, 300)

        self.assertLessEqual(relogio["agora"], gemini_service.ORCAMENTO_PDF_SEGUNDOS)
        self.assertLess(gemini_service.ORCAMENTO_PDF_SEGUNDOS, 120)  # o app espera 120 s


# ---------------------------------------------------------------------------
# Rota de sugestão
# ---------------------------------------------------------------------------

class SugerirPdfTest(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_usuario, self.headers = self.criar_usuario_logado()
        self.id_materia, _ = self.criar_materia_e_assunto(self.headers)  # já tem "Frações"

    def enviar(self, conteudo=None, headers=None, nome="aula.pdf"):
        dados = {} if conteudo is None else {"arquivo": (BytesIO(conteudo), nome, "application/pdf")}
        # closing(EnvironBuilder) fecha o stream temporário que o cliente de
        # teste do Werkzeug cria para corpos multipart > 500 KB, evitando
        # ResourceWarning nos testes de 10 MB.
        with closing(EnvironBuilder(
            app=self.app,
            path=f"/materias/{self.id_materia}/assuntos/sugerir-pdf",
            method="POST",
            data=dados,
            headers=headers or self.headers,
            content_type="multipart/form-data",
        )) as builder:
            requisicao = builder.get_request()
            try:
                return self.cliente.open(requisicao)
            finally:
                requisicao.environ["wsgi.input"].close()

    def assertErro(self, resposta, status, trecho):
        self.assertEqual(resposta.status_code, status, resposta.get_json())
        self.assertIn(trecho, resposta.get_json()["erro"])

    # --- arquivo ------------------------------------------------------------

    def test_sem_arquivo(self):
        with patch(GEMINI) as gemini:
            self.assertErro(self.enviar(), 400, "campo arquivo")
        gemini.assert_not_called()

    def test_arquivo_vazio(self):
        with patch(GEMINI) as gemini:
            self.assertErro(self.enviar(b""), 400, "vazio")
        gemini.assert_not_called()

    def test_conteudo_falso_com_extensao_pdf(self):
        with patch(GEMINI) as gemini:
            self.assertErro(self.enviar(b"so texto", nome="falso.pdf"), 400, "não é um PDF")
        gemini.assert_not_called()

    def test_protegido_por_senha(self):
        with patch(GEMINI) as gemini:
            self.assertErro(self.enviar(pdf_valido(senha="x")), 400, "senha")
        gemini.assert_not_called()

    def test_maior_que_10_mb_volta_413_em_json(self):
        # 10 MB + 1 byte: cabe na folga do MAX_CONTENT_LENGTH; quem recusa é o serviço.
        with patch(GEMINI) as gemini:
            self.assertErro(self.enviar(b"%PDF-" + b"0" * (TAMANHO_MAXIMO_PDF - 4)), 413, "10 MB")
        gemini.assert_not_called()

    def test_corpo_acima_do_max_content_length_volta_413_em_json(self):
        # Bem acima da folga: o próprio Flask recusa, e erros.py devolve JSON.
        with patch(GEMINI) as gemini:
            self.assertErro(self.enviar(b"%PDF-" + b"0" * (TAMANHO_MAXIMO_PDF + 200 * 1024)), 413, "10 MB")
        gemini.assert_not_called()

    def test_pdf_grande_fica_na_memoria_e_nao_em_arquivo_temporario(self):
        # Acima de 500 KB o Werkzeug, por padrão, gravaria o upload num arquivo
        # temporário no disco. A RequisicaoEmMemoria troca isso por BytesIO.
        escritor = PdfWriter()
        escritor.add_blank_page(width=200, height=200)
        escritor.add_metadata({"/Keywords": "x" * 800_000})
        saida = BytesIO()
        escritor.write(saida)
        streams = []

        def gemini_falso(*args):
            streams.append(type(request.files["arquivo"].stream))
            return resposta_ia("Porcentagem")

        with patch(GEMINI, side_effect=gemini_falso):
            self.assertEqual(self.enviar(saida.getvalue()).status_code, 200)
        self.assertEqual(streams, [BytesIO])

    # --- resposta da IA -----------------------------------------------------

    def test_sucesso_marca_duplicados_e_conta_uso(self):
        with patch(GEMINI, return_value=resposta_ia("  fraçoes ", "Porcentagem")) as gemini:
            resposta = self.enviar(pdf_valido())

        self.assertEqual(resposta.status_code, 200, resposta.get_json())
        corpo = resposta.get_json()
        self.assertEqual(corpo["sugestoes"], [
            {"nome": "fraçoes", "descricao": "Sobre fraçoes .", "ja_existe": True},
            {"nome": "Porcentagem", "descricao": "Sobre Porcentagem.", "ja_existe": False},
        ])
        self.assertEqual(corpo["uso"], {"usos_hoje": 1, "limite_diario": 30})
        self.assertEqual(uso_de_hoje(self.id_usuario), 1)
        # O PDF foi enviado como bytes, junto com o nome da matéria.
        self.assertTrue(gemini.call_args.args[0].startswith(b"%PDF-"))
        self.assertEqual(gemini.call_args.args[1], "Matemática")
        # Sugerir não cria nada.
        self.assertEqual(Assunto.query.count(), 1)

    def test_resposta_invalida_da_ia_e_502_sem_contar_uso(self):
        mais_de_30 = {"assuntos": [{"nome": f"A{i}"} for i in range(MAXIMO_SUGESTOES + 1)]}
        for invalida in ({"assuntos": "x"}, [], mais_de_30):
            with self.subTest(invalida=str(invalida)[:40]), patch(GEMINI, return_value=(invalida, 10)):
                resposta = self.enviar(pdf_valido())
                self.assertEqual(resposta.status_code, 502)
                self.assertEqual(resposta.get_json(), {"erro": MENSAGEM_502})
        self.assertEqual(uso_de_hoje(self.id_usuario), 0)

    def test_falha_do_gemini_e_502_sem_detalhe_tecnico(self):
        with patch(GEMINI, side_effect=ErroGeracaoIA("erro 500: detalhe interno do Google")):
            resposta = self.enviar(pdf_valido())
        self.assertEqual(resposta.status_code, 502)
        self.assertEqual(resposta.get_json(), {"erro": MENSAGEM_502})
        self.assertEqual(uso_de_hoje(self.id_usuario), 0)

    def test_nenhum_assunto_e_422_e_conta_uso(self):
        with patch(GEMINI, return_value=({"assuntos": [{"nome": ""}]}, 10)):
            self.assertErro(self.enviar(pdf_valido()), 422, "Não encontramos assuntos")
        self.assertEqual(uso_de_hoje(self.id_usuario), 1)

    # --- limite diário ------------------------------------------------------

    def test_limite_diario_e_429_sem_chamar_a_ia(self):
        with patch(GEMINI, return_value=resposta_ia("Porcentagem")):
            self.enviar(pdf_valido())
        registro = UsoIA.query.filter_by(id_usuario=self.id_usuario).one()
        registro.total_requisicoes = self.app.config["LIMITE_DIARIO_IA"]
        db.session.commit()

        with patch(GEMINI) as gemini:
            self.assertErro(self.enviar(pdf_valido()), 429, "limite de 30 usos da IA por dia")
        gemini.assert_not_called()

    def test_pdf_e_chat_dividem_o_mesmo_contador(self):
        db.session.add(UsoIA(id_usuario=self.id_usuario, total_requisicoes=29, tokens_utilizados=0))
        db.session.commit()
        with patch(GEMINI, return_value=resposta_ia("Porcentagem")):
            self.assertEqual(self.enviar(pdf_valido()).status_code, 200)

        conversa = self.cliente.post("/chat/conversas", json={}, headers=self.headers).get_json()
        resposta = self.cliente.post(
            f"/chat/conversas/{conversa['id']}/mensagens", json={"conteudo": "oi"}, headers=self.headers,
        )
        self.assertEqual(resposta.status_code, 429)

    # --- isolamento ---------------------------------------------------------

    def test_outro_aluno_nao_usa_a_materia(self):
        _, headers_b = self.criar_usuario_logado("bia@teste.com")
        with patch(GEMINI) as gemini:
            self.assertErro(self.enviar(pdf_valido(), headers=headers_b), 404, "Matéria não encontrada")
        gemini.assert_not_called()

    def test_uso_de_um_aluno_nao_gasta_o_limite_do_outro(self):
        id_b, headers_b = self.criar_usuario_logado("bia@teste.com")
        with patch(GEMINI, return_value=resposta_ia("Porcentagem")):
            self.enviar(pdf_valido())
        self.assertEqual(uso_de_hoje(self.id_usuario), 1)
        self.assertEqual(uso_de_hoje(id_b), 0)

    def test_sem_token(self):
        resposta = self.cliente.post(f"/materias/{self.id_materia}/assuntos/sugerir-pdf")
        self.assertEqual(resposta.status_code, 401)


# ---------------------------------------------------------------------------
# Rota de criação em lote
# ---------------------------------------------------------------------------

class CriarEmLoteTest(TesteComBanco):
    def setUp(self):
        super().setUp()
        _, self.headers = self.criar_usuario_logado()
        self.id_materia, _ = self.criar_materia_e_assunto(self.headers)  # já tem "Frações"

    def lote(self, assuntos, headers=None):
        return self.cliente.post(
            f"/materias/{self.id_materia}/assuntos/lote",
            json={"assuntos": assuntos}, headers=headers or self.headers,
        )

    def nomes(self):
        return sorted(a.nome for a in Assunto.query.all())

    def test_cria_todos(self):
        resposta = self.lote([
            {"nome": " Porcentagem ", "descricao": "Razões em 100."},
            {"nome": "Regra de três"},
        ])
        self.assertEqual(resposta.status_code, 201, resposta.get_json())
        corpo = resposta.get_json()
        self.assertEqual([a["nome"] for a in corpo], ["Porcentagem", "Regra de três"])
        self.assertTrue(all(isinstance(a["id"], int) for a in corpo))
        self.assertEqual(self.nomes(), ["Frações", "Porcentagem", "Regra de três"])

    def test_um_item_invalido_nao_cria_nenhum(self):
        resposta = self.lote([
            {"nome": "Porcentagem"},
            {"nome": "a" * (LIMITE_NOME_ASSUNTO + 1)},
        ])
        self.assertEqual(resposta.status_code, 400)
        self.assertIn("Assunto 2:", resposta.get_json()["erro"])
        self.assertEqual(self.nomes(), ["Frações"])

    def test_nome_vazio_nao_cria_nenhum(self):
        resposta = self.lote([{"nome": "Porcentagem"}, {"nome": "   "}])
        self.assertEqual(resposta.status_code, 400)
        self.assertEqual(self.nomes(), ["Frações"])

    def test_duplicado_com_existente_nao_cria_nenhum(self):
        resposta = self.lote([{"nome": "Porcentagem"}, {"nome": " FRACOES "}])
        self.assertEqual(resposta.status_code, 409)
        self.assertIn("Já existe", resposta.get_json()["erro"])
        self.assertEqual(self.nomes(), ["Frações"])

    def test_duplicado_dentro_do_lote_nao_cria_nenhum(self):
        resposta = self.lote([{"nome": "Porcentagem"}, {"nome": "porcentagem"}])
        self.assertEqual(resposta.status_code, 409)
        self.assertEqual(self.nomes(), ["Frações"])

    def test_lista_vazia_grande_demais_ou_mal_formada(self):
        self.assertEqual(self.lote([]).status_code, 400)
        self.assertEqual(self.lote("x").status_code, 400)
        self.assertEqual(self.lote(["texto"]).status_code, 400)
        muitos = [{"nome": f"A{i}"} for i in range(MAXIMO_SUGESTOES + 1)]
        self.assertEqual(self.lote(muitos).status_code, 400)
        self.assertEqual(self.nomes(), ["Frações"])

    def test_falha_no_banco_nao_deixa_nada_gravado(self):
        with patch("app.routes.assuntos.db.session.commit", side_effect=RuntimeError("banco caiu")):
            resposta = self.lote([{"nome": "Porcentagem"}, {"nome": "Regra de três"}])
        self.assertEqual(resposta.status_code, 500)
        self.assertEqual(self.nomes(), ["Frações"])

    def test_outro_aluno_nao_cria_na_materia(self):
        _, headers_b = self.criar_usuario_logado("bia@teste.com")
        resposta = self.lote([{"nome": "Invasão"}], headers=headers_b)
        self.assertEqual(resposta.status_code, 404)
        self.assertEqual(self.nomes(), ["Frações"])
