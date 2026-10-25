"""
Testes do Perfil (US04): ver dados, editar nome, trocar a senha estando logado
e excluir a conta. A prova de que a exclusão apaga todas as tabelas fica em
test_excluir_conta.py.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_perfil -v
"""

from datetime import datetime
from unittest.mock import patch

from sqlalchemy import event

from app.extensions import db
from app.models import Usuario
from app.utils.validacao import LIMITE_NOME_USUARIO

from tests.base import SENHA_PADRAO, TesteComBanco

NOVA_SENHA = "outra-senha-456"
MENSAGEM_SENHA_ALTERADA = "Sua senha foi alterada. Faça login novamente."
MENSAGEM_USUARIO_INEXISTENTE = "Usuário não encontrado. Faça login novamente."


def bearer(token):
    return {"Authorization": "Bearer " + token}


class BasePerfil(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_usuario, self.headers = self.criar_usuario_logado("ana@teste.com")

    def assertErro(self, resposta, status, mensagem=None):
        self.assertEqual(resposta.status_code, status, resposta.get_data(as_text=True))
        corpo = resposta.get_json()
        self.assertIn("erro", corpo)
        if mensagem is not None:
            self.assertEqual(corpo["erro"], mensagem)


class ObterPerfilTest(BasePerfil):
    def test_devolve_os_dados_do_aluno_logado(self):
        resposta = self.cliente.get("/perfil", headers=self.headers)
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(
            resposta.get_json(), {"id": self.id_usuario, "nome": "Maria", "email": "ana@teste.com"}
        )

    def test_sem_token_da_401(self):
        self.assertErro(self.cliente.get("/perfil"), 401)


class AlterarNomeTest(BasePerfil):
    def alterar(self, nome):
        return self.cliente.put("/perfil", json={"nome": nome}, headers=self.headers)

    def test_salva_o_nome_sem_espacos_nas_pontas(self):
        resposta = self.alterar("  Ana Souza  ")
        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(resposta.get_json()["nome"], "Ana Souza")
        # O login seguinte já devolve o nome novo (o app salva no aparelho).
        self.assertEqual(self.entrar("ana@teste.com").get_json()["usuario"]["nome"], "Ana Souza")

    def test_aceita_nome_no_limite_da_coluna(self):
        self.assertEqual(self.alterar("a" * LIMITE_NOME_USUARIO).status_code, 200)

    def test_recusa_nome_invalido_sem_alterar_o_salvo(self):
        for nome in [None, "", "   ", 123, ["a"], "a" * (LIMITE_NOME_USUARIO + 1)]:
            with self.subTest(nome=nome):
                self.assertErro(self.alterar(nome), 400)
        self.assertEqual(db.session.get(Usuario, self.id_usuario).nome, "Maria")

    def test_recusa_corpo_que_nao_e_objeto(self):
        resposta = self.cliente.put("/perfil", json=["Ana"], headers=self.headers)
        self.assertErro(resposta, 400)

    def test_email_enviado_junto_e_ignorado(self):
        resposta = self.cliente.put(
            "/perfil", json={"nome": "Ana", "email": "outro@teste.com"}, headers=self.headers
        )
        self.assertEqual(resposta.get_json()["email"], "ana@teste.com")


class CadastroUsaAMesmaRegraDeNomeTest(TesteComBanco):
    def test_cadastro_recusa_nome_so_com_espacos_ou_longo(self):
        for nome in ["   ", "a" * (LIMITE_NOME_USUARIO + 1)]:
            with self.subTest(nome=nome):
                self.assertEqual(self.registrar("x@teste.com", nome=nome).status_code, 400)


class AlterarSenhaTest(BasePerfil):
    def alterar(self, senha_atual=SENHA_PADRAO, nova_senha=NOVA_SENHA, headers=None):
        return self.cliente.put(
            "/perfil/senha",
            json={"senha_atual": senha_atual, "nova_senha": nova_senha},
            headers=headers or self.headers,
        )

    def test_senha_atual_errada_da_403_sem_detalhes_e_nao_troca(self):
        self.assertErro(self.alterar(senha_atual="errada"), 403, "Senha atual incorreta.")
        self.assertEqual(self.entrar("ana@teste.com").status_code, 200)
        # 403 não derruba a sessão: o mesmo token continua valendo.
        self.assertEqual(self.cliente.get("/perfil", headers=self.headers).status_code, 200)

    def test_nova_senha_curta_da_400(self):
        self.assertErro(self.alterar(nova_senha="123"), 400)

    def test_campos_ausentes_ou_de_tipo_errado_dao_400(self):
        for corpo in [{}, {"senha_atual": SENHA_PADRAO}, {"senha_atual": 1, "nova_senha": NOVA_SENHA}]:
            with self.subTest(corpo=corpo):
                resposta = self.cliente.put("/perfil/senha", json=corpo, headers=self.headers)
                self.assertErro(resposta, 400)

    def test_troca_mantem_este_aparelho_e_derruba_os_outros(self):
        outro_aparelho = self.entrar("ana@teste.com").get_json()

        resposta = self.alterar()
        self.assertEqual(resposta.status_code, 200)
        corpo = resposta.get_json()
        self.assertEqual(corpo["usuario"]["id"], self.id_usuario)

        # Este aparelho: tokens novos funcionam.
        self.assertEqual(self.cliente.get("/perfil", headers=bearer(corpo["token_acesso"])).status_code, 200)
        self.assertEqual(
            self.cliente.post("/auth/refresh", headers=bearer(corpo["token_atualizacao"])).status_code, 200
        )

        # Tokens antigos (deste e do outro aparelho) são recusados.
        antigos = [
            ("/perfil", "get", self.headers),
            ("/perfil", "get", bearer(outro_aparelho["token_acesso"])),
            ("/auth/refresh", "post", bearer(outro_aparelho["token_atualizacao"])),
        ]
        for rota, metodo, headers in antigos:
            with self.subTest(rota=rota, headers=headers):
                resposta = getattr(self.cliente, metodo)(rota, headers=headers)
                self.assertErro(resposta, 401, MENSAGEM_SENHA_ALTERADA)

        self.assertEqual(self.entrar("ana@teste.com", NOVA_SENHA).status_code, 200)
        self.assertEqual(self.entrar("ana@teste.com").status_code, 401)

    def test_duas_trocas_no_mesmo_segundo_derrubam_os_tokens_da_primeira(self):
        instante = datetime(2026, 10, 14, 15, 0, 0)
        with patch("app.utils.datas.agora_utc", return_value=instante):
            primeira = self.alterar().get_json()
            segunda = self.alterar(
                senha_atual=NOVA_SENHA, nova_senha="terceira-789", headers=bearer(primeira["token_acesso"])
            )
        self.assertEqual(segunda.status_code, 200)
        self.assertErro(
            self.cliente.get("/perfil", headers=bearer(primeira["token_acesso"])), 401, MENSAGEM_SENHA_ALTERADA
        )
        self.assertEqual(
            self.cliente.get("/perfil", headers=bearer(segunda.get_json()["token_acesso"])).status_code, 200
        )


class ExcluirContaTest(BasePerfil):
    def excluir(self, corpo):
        return self.cliente.delete("/perfil", json=corpo, headers=self.headers)

    def test_senha_errada_da_403_e_nada_e_apagado(self):
        self.assertErro(self.excluir({"senha": "errada"}), 403, "Senha incorreta.")
        self.assertIsNotNone(db.session.get(Usuario, self.id_usuario))

    def test_senha_ausente_ou_de_tipo_errado_da_400(self):
        for corpo in [{}, {"senha": ""}, {"senha": 123}]:
            with self.subTest(corpo=corpo):
                self.assertErro(self.excluir(corpo), 400)

    def test_exclui_a_conta_e_os_tokens_dela_param_de_valer(self):
        outro_aparelho = self.entrar("ana@teste.com").get_json()

        resposta = self.excluir({"senha": SENHA_PADRAO})
        self.assertEqual(resposta.status_code, 200)
        self.assertIsNone(db.session.get(Usuario, self.id_usuario))

        # Qualquer rota protegida recusa os tokens da conta excluída (antes, um POST
        # chegaria à rota com um id inexistente e quebraria a FK no MySQL).
        recusados = [
            ("/materias", "post", self.headers),
            ("/perfil", "get", bearer(outro_aparelho["token_acesso"])),
            ("/auth/refresh", "post", bearer(outro_aparelho["token_atualizacao"])),
        ]
        for rota, metodo, headers in recusados:
            with self.subTest(rota=rota):
                resposta = getattr(self.cliente, metodo)(rota, json={"nome": "X"}, headers=headers)
                self.assertErro(resposta, 401, MENSAGEM_USUARIO_INEXISTENTE)

        self.assertEqual(self.entrar("ana@teste.com").status_code, 401)
        # O e-mail fica livre para um cadastro novo.
        self.assertEqual(self.registrar("ana@teste.com").status_code, 201)


class UsuarioConsultadoUmaVezTest(BasePerfil):
    """O blocklist (troca de senha) e o user_lookup buscam o mesmo usuário na
    mesma requisição: a busca deve acontecer uma vez só."""

    def test_uma_unica_consulta_ao_usuario_por_requisicao(self):
        consultas = []

        def contar(conexao, cursor, sql, parametros, contexto, executemany):
            if sql.lstrip().upper().startswith("SELECT") and "FROM usuario" in sql:
                consultas.append(sql)

        # Sessão limpa, como numa requisição real (senão o usuário já estaria em memória).
        db.session.expunge_all()
        event.listen(db.engine, "before_cursor_execute", contar)
        try:
            with patch.object(db.session, "get", wraps=db.session.get) as get:
                resposta = self.cliente.get("/perfil", headers=self.headers)
        finally:
            event.remove(db.engine, "before_cursor_execute", contar)

        self.assertEqual(resposta.status_code, 200)
        self.assertEqual(len(consultas), 1, consultas)
        # Prova direta de que o cache em flask.g foi usado: o get do ORM roda uma vez só
        # (sem o cache, o identity map do SQLAlchemy evitaria o SELECT, mas não esta chamada).
        chamadas_usuario = [c for c in get.call_args_list if c.args and c.args[0] is Usuario]
        self.assertEqual(len(chamadas_usuario), 1)
