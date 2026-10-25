"""
Testes do histórico do chat (B1) e da mensagem genérica do 502 (B4).

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_chat_ordem_e_erro_502 -v
"""

from datetime import datetime
from unittest.mock import patch

from app.extensions import db
from app.models import ConversaIA, MensagemIA, PapelMensagem
from app.services.gemini_service import ErroGeracaoIA, MENSAGEM_IA_INDISPONIVEL

from tests.base import TesteComBanco

DETALHE_TECNICO = "A API do Gemini devolveu erro 500: chave=SEGREDO-123"


class OrdemDasMensagensTest(TesteComBanco):
    def test_ordem_desempata_pelo_id_quando_o_segundo_e_igual(self):
        id_usuario, headers = self.criar_usuario_logado()
        conversa = ConversaIA(id_usuario=id_usuario, titulo="Teste")
        db.session.add(conversa)
        db.session.flush()

        mesmo_segundo = datetime(2026, 10, 14, 12, 0, 0)
        pergunta = MensagemIA(id_conversa=conversa.id, papel=PapelMensagem.usuario,
                              conteudo="pergunta", criado_em=mesmo_segundo)
        resposta = MensagemIA(id_conversa=conversa.id, papel=PapelMensagem.assistente,
                              conteudo="resposta", criado_em=mesmo_segundo)
        db.session.add_all([pergunta, resposta])
        db.session.commit()

        corpo = self.cliente.get(f"/chat/conversas/{conversa.id}", headers=headers).get_json()
        self.assertEqual([m["conteudo"] for m in corpo["mensagens"]], ["pergunta", "resposta"])

    def test_relacionamento_ordena_por_criado_em_e_id(self):
        # No SQLite o empate costuma sair na ordem do id por acaso; no MySQL não.
        # Por isso conferimos também o ORDER BY gerado, que é o que o garante.
        colunas = [c.name for c in ConversaIA.mensagens.property.order_by]
        self.assertEqual(colunas, ["criado_em", "id"])


class Erro502GenericoTest(TesteComBanco):
    def conferir(self, resposta, logs):
        self.assertEqual(resposta.status_code, 502)
        corpo = resposta.get_json()
        self.assertEqual(corpo["erro"], MENSAGEM_IA_INDISPONIVEL)
        self.assertNotIn("SEGREDO", resposta.get_data(as_text=True))
        self.assertTrue(any("SEGREDO-123" in linha for linha in logs.output))

    def test_chat(self):
        _, headers = self.criar_usuario_logado()
        id_conversa = self.cliente.post("/chat/conversas", json={}, headers=headers).get_json()["id"]
        with patch("app.routes.chat.responder", side_effect=ErroGeracaoIA(DETALHE_TECNICO)), \
                self.assertLogs(self.app.logger, level="WARNING") as logs:
            resposta = self.cliente.post(
                f"/chat/conversas/{id_conversa}/mensagens", json={"conteudo": "oi"}, headers=headers)
        self.conferir(resposta, logs)

    def test_questionario(self):
        _, headers = self.criar_usuario_logado()
        id_materia, id_assunto = self.criar_materia_e_assunto(headers)
        with patch("app.routes.questionarios.gerar_questionario", side_effect=ErroGeracaoIA(DETALHE_TECNICO)), \
                self.assertLogs(self.app.logger, level="WARNING") as logs:
            resposta = self.cliente.post(
                f"/materias/{id_materia}/assuntos/{id_assunto}/questionarios/gerar",
                json={"quantidade": 3}, headers=headers)
        self.conferir(resposta, logs)

    def test_flashcards(self):
        _, headers = self.criar_usuario_logado()
        id_materia, id_assunto = self.criar_materia_e_assunto(headers)
        with patch("app.routes.flashcards.gerar_flashcards", side_effect=ErroGeracaoIA(DETALHE_TECNICO)), \
                self.assertLogs(self.app.logger, level="WARNING") as logs:
            resposta = self.cliente.post(
                f"/materias/{id_materia}/assuntos/{id_assunto}/flashcards/gerar",
                json={"quantidade": 3}, headers=headers)
        self.conferir(resposta, logs)
