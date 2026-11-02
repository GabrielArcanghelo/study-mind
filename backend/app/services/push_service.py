"""
Envio de push. Dois modos, escolhidos por PUSH_MODO no .env:

- "simulado" (padrão): não chama o Firebase; quem chama imprime no terminal.
- "fcm": envia pela API HTTP v1 do Firebase Cloud Messaging.

Mensagem só de dados no web: quem exibe é o service worker. O link automático
do FCM (fcm_options.link) só aceita HTTPS e não funcionaria em localhost.

A coluna dispositivos.token_fcm guarda o Firebase Installation ID (FID), que
substituiu o token de registro (descontinuado pelo Firebase). Por isso a
mensagem usa `fids`, e não `tokens`.
"""

import threading
from dataclasses import dataclass

import firebase_admin
from firebase_admin import credentials, messaging
from firebase_admin.exceptions import FirebaseError, InvalidArgumentError
from flask import current_app

TEMPO_LIMITE_FCM = 10  # segundos; o padrão do SDK é 120 e prenderia o agendador
VALIDADE_SEGUNDOS = 3600  # um lembrete de sessão velho não ajuda ninguém
NOME_APP_FIREBASE = "study-mind"

_trava_inicializacao = threading.Lock()  # os jobs rodam em threads do agendador


class ErroEnvioPush(Exception):
    """Falha de configuração, de rede ou de todos os envios."""


@dataclass
class ResultadoEnvio:
    enviados: int
    invalidos: list  # tokens a remover do banco


def modo_real():
    return current_app.config["PUSH_MODO"] == "fcm"


def _app_firebase():
    with _trava_inicializacao:
        try:
            return firebase_admin.get_app(NOME_APP_FIREBASE)
        except ValueError:
            pass  # ainda não inicializado

        caminho = current_app.config["FIREBASE_CREDENCIAIS"]
        if not caminho:
            raise ErroEnvioPush("PUSH_MODO=fcm, mas FIREBASE_CREDENCIAIS não está no .env.")
        try:
            credencial = credentials.Certificate(caminho)
        except (OSError, ValueError) as exc:
            # Só o tipo do erro: a mensagem poderia citar o conteúdo do arquivo.
            raise ErroEnvioPush(f"Arquivo da conta de serviço inválido: {type(exc).__name__}") from exc
        return firebase_admin.initialize_app(
            credencial, {"httpTimeout": TEMPO_LIMITE_FCM}, name=NOME_APP_FIREBASE,
        )


def _montar_mensagem(tokens, titulo, corpo, dados):
    return messaging.MulticastMessage(
        fids=tokens,
        data={"titulo": titulo, "corpo": corpo, **dados},
        android=messaging.AndroidConfig(
            priority="high",
            ttl=VALIDADE_SEGUNDOS,
            notification=messaging.AndroidNotification(title=titulo, body=corpo),
        ),
        webpush=messaging.WebpushConfig(
            headers={"Urgency": "high", "TTL": str(VALIDADE_SEGUNDOS)},
        ),
    )


def _tokens_invalidos(tokens, respostas):
    """
    UNREGISTERED e SENDER_ID_MISMATCH: o token nunca mais vai funcionar.
    INVALID_ARGUMENT também pode ser defeito da mensagem. Só conta como token
    ruim se outro envio da mesma mensagem deu certo; assim um bug no payload
    não apaga os dispositivos de todo mundo.
    """
    algum_sucesso = any(r.success for r in respostas)
    invalidos = []
    for token, resposta in zip(tokens, respostas):
        erro = resposta.exception
        definitivo = isinstance(erro, (messaging.UnregisteredError, messaging.SenderIdMismatchError))
        if definitivo or (algum_sucesso and isinstance(erro, InvalidArgumentError)):
            invalidos.append(token)
    return invalidos


def enviar(tokens, titulo, corpo, dados):
    """Envia para todos os dispositivos e informa quantos receberam e quais tokens remover."""
    try:
        lote = messaging.send_each_for_multicast(
            _montar_mensagem(tokens, titulo, corpo, dados), app=_app_firebase(),
        )
    except (FirebaseError, ValueError) as exc:
        raise ErroEnvioPush(type(exc).__name__) from exc
    return ResultadoEnvio(lote.success_count, _tokens_invalidos(tokens, lote.responses))
