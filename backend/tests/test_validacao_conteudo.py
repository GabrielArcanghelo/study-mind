"""
Testes da validação de matérias, assuntos e anotações (POST e PUT): campos
vazios, nulos, de tipo errado ou acima do limite devem dar 400 com
{"erro": "..."} — nunca 500 — e não podem alterar o que já está salvo.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_validacao_conteudo -v
"""

from app.models import Anotacao, Assunto, Materia, Usuario
from app.utils.validacao import (
    LIMITE_BYTES_TEXT,
    LIMITE_COR_MATERIA,
    LIMITE_NOME_ASSUNTO,
    LIMITE_NOME_MATERIA,
    LIMITE_NOME_USUARIO,
    LIMITE_TITULO_ANOTACAO,
)

from tests.base import TesteComBanco

# Valores que nunca são um nome/título válido.
VAZIOS = [None, "", "   ", "\n\t "]
NAO_TEXTO = [123, True, ["a"], {"a": 1}]


class ConstantesTest(TesteComBanco):
    def test_limites_batem_com_as_colunas_do_banco(self):
        self.assertEqual(LIMITE_NOME_MATERIA, Materia.__table__.c.nome.type.length)
        self.assertEqual(LIMITE_COR_MATERIA, Materia.__table__.c.cor.type.length)
        self.assertEqual(LIMITE_NOME_ASSUNTO, Assunto.__table__.c.nome.type.length)
        self.assertEqual(LIMITE_TITULO_ANOTACAO, Anotacao.__table__.c.titulo.type.length)
        # Mesmo valor de Validadores.tamanhoMaximoNome no app (frontend/lib/core/utils/validadores.dart).
        self.assertEqual(LIMITE_NOME_USUARIO, Usuario.__table__.c.nome.type.length)


class BaseDeValidacao(TesteComBanco):
    def setUp(self):
        super().setUp()
        _, self.headers = self.criar_usuario_logado()

    def assertErro400(self, resposta, trecho=None):
        self.assertEqual(resposta.status_code, 400, resposta.get_data(as_text=True))
        corpo = resposta.get_json()
        self.assertEqual(list(corpo), ["erro"])
        if trecho:
            self.assertIn(trecho, corpo["erro"])


class MateriaPostTest(BaseDeValidacao):
    def criar(self, **campos):
        return self.cliente.post("/materias", json=campos, headers=self.headers)

    def test_nome_vazio_ausente_ou_nulo_da_400(self):
        for valor in VAZIOS:
            with self.subTest(nome=valor):
                self.assertErro400(self.criar(nome=valor), "obrigatório")
        self.assertErro400(self.criar(), "obrigatório")

    def test_nome_que_nao_e_texto_da_400(self):
        for valor in NAO_TEXTO:
            with self.subTest(nome=valor):
                self.assertErro400(self.criar(nome=valor), "deve ser um texto")

    def test_nome_no_limite_passa_e_acima_do_limite_da_400(self):
        self.assertEqual(self.criar(nome="a" * LIMITE_NOME_MATERIA).status_code, 201)
        self.assertErro400(self.criar(nome="a" * (LIMITE_NOME_MATERIA + 1)), "100 caracteres")

    def test_limite_conta_caracteres_e_nao_bytes(self):
        resposta = self.criar(nome="ã" * LIMITE_NOME_MATERIA)
        self.assertEqual(resposta.status_code, 201)

    def test_nome_e_salvo_sem_espacos_nas_pontas(self):
        resposta = self.criar(nome="  Física  ")
        self.assertEqual(resposta.get_json()["nome"], "Física")

    def test_cor_no_limite_passa_e_acima_do_limite_da_400(self):
        self.assertEqual(self.criar(nome="A", cor="#1E88E5").status_code, 201)
        self.assertErro400(self.criar(nome="B", cor="#1E88E5F"), "7 caracteres")

    def test_cor_aceita_hash_e_6_digitos_hexadecimais(self):
        for cor in ["#1E88E5", "#abcdef", "#ABCDEF", "#000000", "#fFfFfF"]:
            with self.subTest(cor=cor):
                resposta = self.criar(nome="X", cor=cor)
                self.assertEqual(resposta.status_code, 201)
                self.assertEqual(resposta.get_json()["cor"], cor)

    def test_cor_fora_do_formato_rrggbb_da_400(self):
        invalidas = [
            "1E88E5",      # sem o #
            "#1E88E",      # 5 dígitos
            "#GGGGGG",     # não é hexadecimal
            "#12345Z",
            "red",
            "#12 456",     # espaço no meio
            "##12345",
            "%1E88E5",
            "#１２３４５６",  # dígitos fullwidth (não são 0-9)
        ]
        for cor in invalidas:
            with self.subTest(cor=cor):
                self.assertErro400(self.criar(nome="X", cor=cor), "#RRGGBB")
        self.assertEqual(Materia.query.count(), 0)

    def test_cor_com_espacos_nas_pontas_e_aparada_antes_de_validar(self):
        resposta = self.criar(nome="X", cor="  #1E88E5 ")
        self.assertEqual(resposta.status_code, 201)
        self.assertEqual(resposta.get_json()["cor"], "#1E88E5")

    def test_cor_nula_ou_em_branco_vira_sem_cor(self):
        for cor in [None, "", "  "]:
            with self.subTest(cor=cor):
                resposta = self.criar(nome="X", cor=cor)
                self.assertEqual(resposta.status_code, 201)
                self.assertIsNone(resposta.get_json()["cor"])

    def test_cor_que_nao_e_texto_da_400(self):
        self.assertErro400(self.criar(nome="X", cor=123), "deve ser um texto")

    def test_corpo_que_nao_e_objeto_json_da_400(self):
        for corpo in [[], [1, 2], "texto", 5]:
            with self.subTest(corpo=corpo):
                resposta = self.cliente.post("/materias", json=corpo, headers=self.headers)
                self.assertErro400(resposta, "objeto JSON")

    def test_recusa_nao_cria_nada(self):
        self.criar(nome="")
        self.assertEqual(Materia.query.count(), 0)


class MateriaPutTest(BaseDeValidacao):
    def setUp(self):
        super().setUp()
        resposta = self.cliente.post(
            "/materias", json={"nome": "Química", "cor": "#E53935"}, headers=self.headers
        )
        self.id = resposta.get_json()["id"]

    def editar(self, **campos):
        return self.cliente.put(f"/materias/{self.id}", json=campos, headers=self.headers)

    def materia_salva(self):
        return db_get(Materia, self.id)

    def test_nome_vazio_ou_nulo_da_400_e_nao_altera(self):
        for valor in VAZIOS:
            with self.subTest(nome=valor):
                self.assertErro400(self.editar(nome=valor), "obrigatório")
                self.assertEqual(self.materia_salva().nome, "Química")

    def test_nome_que_nao_e_texto_da_400(self):
        for valor in NAO_TEXTO:
            with self.subTest(nome=valor):
                self.assertErro400(self.editar(nome=valor), "deve ser um texto")

    def test_nome_acima_do_limite_da_400_e_nao_altera(self):
        self.assertErro400(self.editar(nome="a" * (LIMITE_NOME_MATERIA + 1)), "100 caracteres")
        self.assertEqual(self.materia_salva().nome, "Química")

    def test_cor_acima_do_limite_da_400(self):
        self.assertErro400(self.editar(cor="#1E88E5F"), "7 caracteres")
        self.assertEqual(self.materia_salva().cor, "#E53935")

    def test_cor_fora_do_formato_rrggbb_da_400_e_nao_altera(self):
        for cor in ["1E88E5", "#12345", "#GGGGGG", "azul", 123456]:
            with self.subTest(cor=cor):
                resposta = self.editar(cor=cor)
                self.assertEqual(resposta.status_code, 400)
                self.assertEqual(list(resposta.get_json()), ["erro"])
                self.assertEqual(self.materia_salva().cor, "#E53935")

    def test_cor_valida_no_formato_rrggbb_atualiza(self):
        resposta = self.editar(cor="#1e88e5")
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(resposta.get_json()["cor"], "#1e88e5")

    def test_cor_nula_remove_a_cor(self):
        resposta = self.editar(nome="Química", cor=None)
        self.assertEqual(resposta.status_code, 200)
        self.assertIsNone(resposta.get_json()["cor"])

    def test_edicao_parcial_valida_altera_so_o_enviado(self):
        resposta = self.editar(nome="  Química Orgânica ")
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(resposta.get_json()["nome"], "Química Orgânica")
        self.assertEqual(resposta.get_json()["cor"], "#E53935")

    def test_corpo_vazio_continua_sem_alterar_nada(self):
        resposta = self.cliente.put(f"/materias/{self.id}", json={}, headers=self.headers)
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(resposta.get_json()["nome"], "Química")

    def test_corpo_que_nao_e_objeto_json_da_400(self):
        resposta = self.cliente.put(f"/materias/{self.id}", json=[1], headers=self.headers)
        self.assertErro400(resposta, "objeto JSON")

    def test_materia_inexistente_continua_404_mesmo_com_corpo_invalido(self):
        resposta = self.cliente.put("/materias/9999", json={"nome": ""}, headers=self.headers)
        self.assertEqual(resposta.status_code, 404)


class AssuntoTest(BaseDeValidacao):
    def setUp(self):
        super().setUp()
        self.id_materia, self.id_assunto = self.criar_materia_e_assunto(self.headers)
        self.url = f"/materias/{self.id_materia}/assuntos"

    def criar(self, **campos):
        return self.cliente.post(self.url, json=campos, headers=self.headers)

    def editar(self, **campos):
        return self.cliente.put(
            f"{self.url}/{self.id_assunto}", json=campos, headers=self.headers
        )

    def test_post_nome_vazio_ausente_ou_nulo_da_400(self):
        for valor in VAZIOS:
            with self.subTest(nome=valor):
                self.assertErro400(self.criar(nome=valor), "obrigatório")
        self.assertErro400(self.criar(descricao="x"), "obrigatório")

    def test_post_nome_no_limite_passa_e_acima_da_400(self):
        self.assertEqual(self.criar(nome="a" * LIMITE_NOME_ASSUNTO).status_code, 201)
        self.assertErro400(self.criar(nome="a" * (LIMITE_NOME_ASSUNTO + 1)), "150 caracteres")

    def test_post_nome_que_nao_e_texto_da_400(self):
        self.assertErro400(self.criar(nome=["a"]), "deve ser um texto")

    def test_descricao_em_branco_vira_nula_e_nome_e_aparado(self):
        resposta = self.criar(nome="  Equações ", descricao="   ")
        self.assertEqual(resposta.status_code, 201)
        self.assertEqual(resposta.get_json()["nome"], "Equações")
        self.assertIsNone(resposta.get_json()["descricao"])

    def test_descricao_que_nao_e_texto_da_400(self):
        self.assertErro400(self.criar(nome="X", descricao=5), "deve ser um texto")

    def test_descricao_acima_de_65535_bytes_da_400(self):
        # 40 000 letras "ã" = 40 000 caracteres, mas 80 000 bytes em UTF-8.
        self.assertErro400(self.criar(nome="X", descricao="ã" * 40000), "longo demais")
        self.assertEqual(
            self.criar(nome="Y", descricao="a" * LIMITE_BYTES_TEXT).status_code, 201
        )

    def test_materia_inexistente_continua_404(self):
        resposta = self.cliente.post(
            "/materias/9999/assuntos", json={"nome": ""}, headers=self.headers
        )
        self.assertEqual(resposta.status_code, 404)

    def test_put_nome_vazio_ou_nulo_da_400_e_nao_altera(self):
        for valor in VAZIOS:
            with self.subTest(nome=valor):
                self.assertErro400(self.editar(nome=valor), "obrigatório")
                self.assertEqual(db_get(Assunto, self.id_assunto).nome, "Frações")

    def test_put_nome_acima_do_limite_da_400(self):
        self.assertErro400(self.editar(nome="a" * (LIMITE_NOME_ASSUNTO + 1)), "150 caracteres")

    def test_put_descricao_nula_limpa_e_nome_ausente_nao_muda(self):
        self.editar(descricao="Algo")
        resposta = self.editar(descricao=None)
        self.assertEqual(resposta.status_code, 200)
        self.assertIsNone(resposta.get_json()["descricao"])
        self.assertEqual(resposta.get_json()["nome"], "Frações")

    def test_put_descricao_que_nao_e_texto_da_400(self):
        self.assertErro400(self.editar(descricao=["x"]), "deve ser um texto")


class AnotacaoTest(BaseDeValidacao):
    def setUp(self):
        super().setUp()
        self.id_materia, self.id_assunto = self.criar_materia_e_assunto(self.headers)
        self.url = f"/materias/{self.id_materia}/assuntos/{self.id_assunto}/anotacoes"
        resposta = self.cliente.post(
            self.url, json={"titulo": "Resumo", "conteudo": "Texto"}, headers=self.headers
        )
        self.id = resposta.get_json()["id"]

    def criar(self, **campos):
        return self.cliente.post(self.url, json=campos, headers=self.headers)

    def editar(self, **campos):
        return self.cliente.put(f"/anotacoes/{self.id}", json=campos, headers=self.headers)

    def test_post_titulo_vazio_ausente_ou_nulo_da_400(self):
        for valor in VAZIOS:
            with self.subTest(titulo=valor):
                self.assertErro400(self.criar(titulo=valor, conteudo="x"), "titulo")
        self.assertErro400(self.criar(conteudo="x"), "titulo")

    def test_post_conteudo_vazio_ausente_ou_nulo_da_400(self):
        for valor in VAZIOS:
            with self.subTest(conteudo=valor):
                self.assertErro400(self.criar(titulo="T", conteudo=valor), "conteudo")
        self.assertErro400(self.criar(titulo="T"), "conteudo")

    def test_post_titulo_ou_conteudo_que_nao_e_texto_da_400(self):
        self.assertErro400(self.criar(titulo=1, conteudo="x"), "deve ser um texto")
        self.assertErro400(self.criar(titulo="T", conteudo=["x"]), "deve ser um texto")

    def test_post_titulo_no_limite_passa_e_acima_da_400(self):
        ok = self.criar(titulo="a" * LIMITE_TITULO_ANOTACAO, conteudo="x")
        self.assertEqual(ok.status_code, 201)
        longo = self.criar(titulo="a" * (LIMITE_TITULO_ANOTACAO + 1), conteudo="x")
        self.assertErro400(longo, "150 caracteres")

    def test_post_conteudo_acima_de_65535_bytes_da_400(self):
        self.assertErro400(self.criar(titulo="T", conteudo="ã" * 40000), "longo demais")
        ok = self.criar(titulo="T", conteudo="a" * LIMITE_BYTES_TEXT)
        self.assertEqual(ok.status_code, 201)

    def test_titulo_e_aparado_mas_conteudo_preserva_o_recuo(self):
        resposta = self.criar(titulo="  Aula 1  ", conteudo="  - item\n    - subitem")
        corpo = resposta.get_json()
        self.assertEqual(corpo["titulo"], "Aula 1")
        self.assertEqual(corpo["conteudo"], "  - item\n    - subitem")

    def test_assunto_inexistente_continua_404(self):
        resposta = self.cliente.post(
            f"/materias/{self.id_materia}/assuntos/9999/anotacoes",
            json={"titulo": "", "conteudo": ""},
            headers=self.headers,
        )
        self.assertEqual(resposta.status_code, 404)

    def test_put_titulo_ou_conteudo_vazio_ou_nulo_da_400_e_nao_altera(self):
        for campo in ["titulo", "conteudo"]:
            for valor in VAZIOS:
                with self.subTest(campo=campo, valor=valor):
                    self.assertErro400(self.editar(**{campo: valor}), campo)
        salva = db_get(Anotacao, self.id)
        self.assertEqual((salva.titulo, salva.conteudo), ("Resumo", "Texto"))

    def test_put_titulo_acima_do_limite_da_400(self):
        resposta = self.editar(titulo="a" * (LIMITE_TITULO_ANOTACAO + 1))
        self.assertErro400(resposta, "150 caracteres")

    def test_put_conteudo_acima_de_65535_bytes_da_400(self):
        self.assertErro400(self.editar(conteudo="ã" * 40000), "longo demais")

    def test_put_parcial_valido_altera_so_o_enviado(self):
        resposta = self.editar(titulo=" Novo título ")
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(resposta.get_json()["titulo"], "Novo título")
        self.assertEqual(resposta.get_json()["conteudo"], "Texto")

    def test_put_anotacao_inexistente_continua_404(self):
        resposta = self.cliente.put(
            "/anotacoes/9999", json={"titulo": ""}, headers=self.headers
        )
        self.assertEqual(resposta.status_code, 404)


def db_get(modelo, id_):
    """Lê do banco ignorando objetos em cache da sessão."""
    from app.extensions import db

    db.session.expire_all()
    return db.session.get(modelo, id_)
