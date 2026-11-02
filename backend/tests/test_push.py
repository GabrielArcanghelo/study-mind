"""
Testes do envio de push pelo FCM, com o Firebase simulado (nada vai à rede).

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_push -v
"""

from datetime import datetime, timedelta
from types import SimpleNamespace
from unittest.mock import patch

from firebase_admin import messaging
from firebase_admin.exceptions import InvalidArgumentError, UnavailableError

from app.extensions import db
from app.models import Dispositivo, Notificacao, SessaoEstudo, StatusNotificacao, StatusSessao, TipoSessao
from app.services import push_service
from app.services.notificacao_service import criar_e_enviar, job_lembretes_sessao
from app.utils import datas

from tests.base import TesteComBanco

ENVIO_FIREBASE = "app.services.push_service.messaging.send_each_for_multicast"
APP_FIREBASE = "app.services.push_service._app_firebase"


def _nao_registrado():
    return messaging.UnregisteredError("token não registrado")


def _argumento_invalido():
    return InvalidArgumentError("argumento inválido")


class TestePush(TesteComBanco):
    def setUp(self):
        super().setUp()
        self.id_ana, self.headers_ana = self.criar_usuario_logado("ana@teste.com")
        self.id_bia, _ = self.criar_usuario_logado("bia@teste.com")
        self.app.config.update(PUSH_MODO="fcm")

    def criar_dispositivos(self, id_usuario, *tokens):
        for token in tokens:
            db.session.add(Dispositivo(id_usuario=id_usuario, token_fcm=token, plataforma="web"))
        db.session.commit()

    def tokens_no_banco(self, id_usuario):
        # O rollback prova que a mudança foi mesmo gravada, e não só feita na sessão.
        db.session.rollback()
        return {d.token_fcm for d in Dispositivo.query.filter_by(id_usuario=id_usuario).all()}

    def notificar(self, erros_por_token=None, **campos):
        """
        Envia com o Firebase simulado: cada token em `erros_por_token` falha com
        aquele erro; os demais dão certo. Devolve (notificação, mock do envio).
        """
        erros = erros_por_token or {}

        def responder(mensagem, app=None):
            respostas = [
                SimpleNamespace(success=token not in erros, exception=erros.get(token))
                for token in mensagem.fids
            ]
            return SimpleNamespace(
                responses=respostas,
                success_count=sum(1 for r in respostas if r.success),
            )

        with patch(APP_FIREBASE), patch(ENVIO_FIREBASE, side_effect=responder) as envio:
            notificacao = criar_e_enviar(self.id_ana, "teste", "Título", "Corpo", **campos)
        return notificacao, envio


class StatusDaNotificacaoTest(TestePush):
    def test_sem_dispositivo_fica_enviada_e_nao_chama_o_firebase(self):
        notificacao, envio = self.notificar()

        envio.assert_not_called()
        self.assertEqual(notificacao.status, StatusNotificacao.enviada)
        self.assertIsNotNone(notificacao.enviado_em)

    def test_modo_simulado_nao_chama_o_firebase(self):
        self.app.config.update(PUSH_MODO="simulado")
        self.criar_dispositivos(self.id_ana, "token-a")

        notificacao, envio = self.notificar()

        envio.assert_not_called()
        self.assertEqual(notificacao.status, StatusNotificacao.enviada)
        self.assertEqual(self.tokens_no_banco(self.id_ana), {"token-a"})

    def test_envia_para_todos_os_dispositivos_do_aluno_e_so_os_dele(self):
        self.criar_dispositivos(self.id_ana, "token-a", "token-b")
        self.criar_dispositivos(self.id_bia, "token-da-bia")

        notificacao, envio = self.notificar()

        mensagem = envio.call_args.args[0]
        self.assertCountEqual(mensagem.fids, ["token-a", "token-b"])
        self.assertEqual(notificacao.status, StatusNotificacao.enviada)

    def test_todos_os_envios_falham_fica_falhou_e_continua_visivel(self):
        self.criar_dispositivos(self.id_ana, "token-a", "token-b")

        notificacao, _ = self.notificar({
            "token-a": UnavailableError("fora do ar"),
            "token-b": UnavailableError("fora do ar"),
        })

        self.assertEqual(notificacao.status, StatusNotificacao.falhou)
        self.assertIsNone(notificacao.enviado_em)
        (item,) = self.cliente.get("/notificacoes", headers=self.headers_ana).get_json()
        self.assertEqual(item["status"], "falhou")

    def test_falha_temporaria_nao_remove_dispositivo(self):
        self.criar_dispositivos(self.id_ana, "token-a")

        self.notificar({"token-a": UnavailableError("fora do ar")})

        self.assertEqual(self.tokens_no_banco(self.id_ana), {"token-a"})

    def test_erro_inesperado_do_sdk_vira_falhou(self):
        self.criar_dispositivos(self.id_ana, "token-a")

        with patch(APP_FIREBASE), patch(ENVIO_FIREBASE, side_effect=RuntimeError("inesperado")):
            notificacao = criar_e_enviar(self.id_ana, "teste", "Título", "Corpo")

        self.assertEqual(notificacao.status, StatusNotificacao.falhou)

    def test_sem_caminho_da_credencial_vira_falhou(self):
        self.criar_dispositivos(self.id_ana, "token-a")

        notificacao = criar_e_enviar(self.id_ana, "teste", "Título", "Corpo")

        self.assertEqual(notificacao.status, StatusNotificacao.falhou)

    def test_arquivo_da_credencial_inexistente_vira_falhou(self):
        self.app.config.update(FIREBASE_CREDENCIAIS="segredos/nao-existe.json")
        self.criar_dispositivos(self.id_ana, "token-a")

        notificacao = criar_e_enviar(self.id_ana, "teste", "Título", "Corpo")

        self.assertEqual(notificacao.status, StatusNotificacao.falhou)

    def test_notificacao_ja_esta_gravada_quando_o_firebase_e_chamado(self):
        self.criar_dispositivos(self.id_ana, "token-a")
        vistos = []

        def responder(mensagem, app=None):
            # Se a gravação não tivesse sido confirmada, o rollback a apagaria.
            db.session.rollback()
            vistos.append(Notificacao.query.one().status)
            return SimpleNamespace(
                responses=[SimpleNamespace(success=True, exception=None)],
                success_count=1,
            )

        with patch(APP_FIREBASE), patch(ENVIO_FIREBASE, side_effect=responder):
            criar_e_enviar(self.id_ana, "teste", "Título", "Corpo")

        self.assertEqual(vistos, [StatusNotificacao.pendente])

    def test_chave_repetida_nao_envia_de_novo(self):
        self.criar_dispositivos(self.id_ana, "token-a")

        primeira, _ = self.notificar(chave="sessao:1:lembrete")
        segunda, envio = self.notificar(chave="sessao:1:lembrete")

        self.assertIsNotNone(primeira)
        self.assertIsNone(segunda)
        envio.assert_not_called()

    def test_falha_no_envio_nao_derruba_o_job(self):
        self.criar_dispositivos(self.id_ana, "token-a")
        agora = datas.agora_utc().replace(microsecond=0)
        db.session.add(SessaoEstudo(
            id_usuario=self.id_ana,
            titulo="Revisar frações",
            tipo_sessao=TipoSessao.livre,
            inicio_previsto=agora + timedelta(minutes=5),
            fim_previsto=agora + timedelta(minutes=35),
            status=StatusSessao.pendente,
        ))
        db.session.commit()

        with patch(APP_FIREBASE), patch(ENVIO_FIREBASE, side_effect=RuntimeError("inesperado")):
            job_lembretes_sessao()

        self.assertEqual(Notificacao.query.one().status, StatusNotificacao.falhou)


class RemocaoDeTokensTest(TestePush):
    def test_sucesso_parcial_fica_enviada_e_remove_so_o_nao_registrado(self):
        self.criar_dispositivos(self.id_ana, "token-bom", "token-velho")

        notificacao, _ = self.notificar({"token-velho": _nao_registrado()})

        self.assertEqual(notificacao.status, StatusNotificacao.enviada)
        self.assertEqual(self.tokens_no_banco(self.id_ana), {"token-bom"})

    def test_todos_nao_registrados_fica_falhou_e_remove_mesmo_assim(self):
        self.criar_dispositivos(self.id_ana, "token-a", "token-b")

        notificacao, _ = self.notificar({"token-a": _nao_registrado(), "token-b": _nao_registrado()})

        self.assertEqual(notificacao.status, StatusNotificacao.falhou)
        self.assertEqual(self.tokens_no_banco(self.id_ana), set())

    def test_token_de_outro_projeto_e_removido(self):
        self.criar_dispositivos(self.id_ana, "token-bom", "token-de-outro-projeto")

        self.notificar({"token-de-outro-projeto": messaging.SenderIdMismatchError("outro projeto")})

        self.assertEqual(self.tokens_no_banco(self.id_ana), {"token-bom"})

    def test_argumento_invalido_com_outro_sucesso_remove(self):
        self.criar_dispositivos(self.id_ana, "token-bom", "token-ruim")

        self.notificar({"token-ruim": _argumento_invalido()})

        self.assertEqual(self.tokens_no_banco(self.id_ana), {"token-bom"})

    def test_argumento_invalido_em_todos_nao_remove(self):
        # Pode ser defeito da mensagem: não dá para culpar os tokens.
        self.criar_dispositivos(self.id_ana, "token-a", "token-b")

        notificacao, _ = self.notificar({"token-a": _argumento_invalido(), "token-b": _argumento_invalido()})

        self.assertEqual(notificacao.status, StatusNotificacao.falhou)
        self.assertEqual(self.tokens_no_banco(self.id_ana), {"token-a", "token-b"})

    def test_nao_mexe_nos_dispositivos_de_outro_aluno(self):
        self.criar_dispositivos(self.id_ana, "token-velho")
        self.criar_dispositivos(self.id_bia, "token-da-bia")

        self.notificar({"token-velho": _nao_registrado()})

        self.assertEqual(self.tokens_no_banco(self.id_bia), {"token-da-bia"})


class PayloadTest(TestePush):
    def mensagem_enviada(self, **campos):
        self.criar_dispositivos(self.id_ana, "token-a")
        _, envio = self.notificar(**campos)
        return envio.call_args.args[0]

    def criar_sessao(self):
        agora = datetime(2026, 11, 2, 15, 0, 0)
        sessao = SessaoEstudo(
            id_usuario=self.id_ana,
            titulo="Revisar frações",
            tipo_sessao=TipoSessao.livre,
            inicio_previsto=agora,
            fim_previsto=agora + timedelta(minutes=30),
            status=StatusSessao.pendente,
        )
        db.session.add(sessao)
        db.session.commit()
        return sessao.id

    def test_dados_levam_o_necessario_para_abrir_a_tela_certa(self):
        id_sessao = self.criar_sessao()

        mensagem = self.mensagem_enviada(id_sessao=id_sessao)

        self.assertEqual(mensagem.data, {
            "titulo": "Título",
            "corpo": "Corpo",
            "id_notificacao": str(Notificacao.query.one().id),
            "tipo": "teste",
            "id_sessao": str(id_sessao),
        })

    def test_sem_sessao_o_campo_nao_vai_na_mensagem(self):
        mensagem = self.mensagem_enviada()

        self.assertNotIn("id_sessao", mensagem.data)

    def test_web_so_de_dados_e_android_com_notificacao(self):
        mensagem = self.mensagem_enviada()

        self.assertIsNone(mensagem.notification)
        self.assertIsNone(mensagem.webpush.notification)
        self.assertEqual(mensagem.android.notification.title, "Título")
        self.assertEqual(mensagem.android.notification.body, "Corpo")

    def test_o_codificador_real_do_sdk_aceita_a_mensagem(self):
        # O mock do envio aceitaria qualquer coisa; o codificador valida o
        # formato de verdade (ex.: valor que não é texto vira ValueError).
        multicast = push_service._montar_mensagem(
            ["token-a"], "Título", "Corpo", {"tipo": "teste", "id_notificacao": "1"},
        )

        corpo = messaging._MessagingService.encode_message(messaging.Message(
            fid="token-a",
            data=multicast.data,
            android=multicast.android,
            webpush=multicast.webpush,
        ))

        self.assertEqual(corpo["fid"], "token-a")
        self.assertEqual(corpo["data"]["tipo"], "teste")
        self.assertEqual(corpo["webpush"]["headers"]["TTL"], "3600")
        self.assertEqual(corpo["android"]["ttl"], "3600s")
        self.assertNotIn("notification", corpo)
        self.assertNotIn("notification", corpo["webpush"])
