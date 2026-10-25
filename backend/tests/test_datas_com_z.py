"""
Testes da convenção de datas da API: todo datetime sai em ISO 8601 UTC com sufixo Z.

Dashboard e questionários recebem registros inseridos direto no banco,
sem passar pelo Gemini.
"""

import unittest
from datetime import datetime

from app.extensions import db
from app.models import DominioAssunto, OrigemQuestionario, Questionario

from tests.base import TesteComBanco, termina_em_z


class AnotacoesDatasTest(TesteComBanco):
    def setUp(self):
        super().setUp()
        _, self.headers = self.criar_usuario_logado()
        id_materia, id_assunto = self.criar_materia_e_assunto(self.headers)
        self.base = f"/materias/{id_materia}/assuntos/{id_assunto}/anotacoes"
        resposta = self.cliente.post(
            self.base, json={"titulo": "T", "conteudo": "C"}, headers=self.headers
        )
        self.anotacao_criada = resposta.get_json()

    def test_post_devolve_criado_em_com_z(self):
        self.assertTrue(termina_em_z(self.anotacao_criada.get("criado_em")), self.anotacao_criada)

    def test_listagem_devolve_atualizado_em_com_z(self):
        lista = self.cliente.get(self.base, headers=self.headers).get_json()

        self.assertTrue(termina_em_z(lista[0].get("atualizado_em")), lista)

    def test_detalhe_devolve_as_duas_datas_com_z(self):
        id_anotacao = self.anotacao_criada["id"]

        detalhe = self.cliente.get(f"/anotacoes/{id_anotacao}", headers=self.headers).get_json()

        self.assertTrue(termina_em_z(detalhe.get("criado_em")), detalhe)
        self.assertTrue(termina_em_z(detalhe.get("atualizado_em")), detalhe)

    def test_put_devolve_atualizado_em_com_z(self):
        id_anotacao = self.anotacao_criada["id"]

        corpo = self.cliente.put(
            f"/anotacoes/{id_anotacao}", json={"titulo": "Novo"}, headers=self.headers
        ).get_json()

        self.assertTrue(termina_em_z(corpo.get("atualizado_em")), corpo)


class DashboardDatasTest(TesteComBanco):
    def test_ultima_vez_estudado_com_z(self):
        id_usuario, headers = self.criar_usuario_logado()
        _, id_assunto = self.criar_materia_e_assunto(headers)
        db.session.add(DominioAssunto(
            id_usuario=id_usuario, id_assunto=id_assunto, coeficiente_dominio=50,
            total_interacoes=2, interacoes_corretas=1,
            ultima_vez_estudado=datetime(2026, 10, 13, 15, 0),
        ))
        db.session.commit()

        resposta = self.cliente.get("/dashboard", headers=headers)

        self.assertEqual(resposta.status_code, 200)
        assunto = resposta.get_json()["materias"][0]["assuntos"][0]
        self.assertTrue(termina_em_z(assunto.get("ultima_vez_estudado")), assunto)


class QuestionariosDatasTest(TesteComBanco):
    def test_listagem_devolve_criado_em_com_z(self):
        _, headers = self.criar_usuario_logado()
        id_materia, id_assunto = self.criar_materia_e_assunto(headers)
        db.session.add(Questionario(id_assunto=id_assunto, origem=OrigemQuestionario.ia))
        db.session.commit()

        lista = self.cliente.get(
            f"/materias/{id_materia}/assuntos/{id_assunto}/questionarios", headers=headers
        ).get_json()

        self.assertTrue(termina_em_z(lista[0].get("criado_em")), lista)


if __name__ == "__main__":
    unittest.main()
