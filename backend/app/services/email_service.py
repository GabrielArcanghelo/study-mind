"""
Envio de e-mail. Dois modos, escolhidos por EMAIL_MODO no .env:

- "simulado" (padrão): imprime a mensagem no terminal, como o [PUSH SIMULADO].
- "smtp": envia de verdade pelo SMTP do Gmail, com smtplib (biblioteca padrão).

As credenciais ficam só no .env do back-end.
"""

import smtplib
import threading
from email.message import EmailMessage

from flask import current_app

TEMPO_LIMITE_SMTP = 10  # segundos; sem isso um servidor travado prenderia a thread


class ErroEnvioEmail(Exception):
    """Falha ao enviar. Quem chama registra no log; o aluno nunca vê o detalhe."""


def enviar_email(destinatario, assunto, corpo):
    config = current_app.config

    if config["EMAIL_MODO"] != "smtp":
        print(f"[E-MAIL SIMULADO] para={destinatario} | {assunto}\n{corpo}", flush=True)
        return

    if not config["SMTP_USUARIO"] or not config["SMTP_SENHA"]:
        raise ErroEnvioEmail("EMAIL_MODO=smtp, mas SMTP_USUARIO ou SMTP_SENHA não estão no .env.")

    mensagem = EmailMessage()
    mensagem["From"] = config["EMAIL_REMETENTE"] or config["SMTP_USUARIO"]
    mensagem["To"] = destinatario
    mensagem["Subject"] = assunto
    mensagem.set_content(corpo)

    try:
        with smtplib.SMTP(config["SMTP_SERVIDOR"], config["SMTP_PORTA"], timeout=TEMPO_LIMITE_SMTP) as servidor:
            servidor.starttls()  # criptografa a conexão antes de mandar a senha
            servidor.login(config["SMTP_USUARIO"], config["SMTP_SENHA"])
            servidor.send_message(mensagem)
    except (smtplib.SMTPException, OSError) as exc:
        raise ErroEnvioEmail(str(exc)) from exc


def enviar_em_segundo_plano(destinatario, assunto, corpo):
    """
    Envia sem prender a resposta (o SMTP leva alguns segundos). Usado pela troca
    de e-mail do Perfil. Em teste (PROCESSAR_EM_SEGUNDO_PLANO=False) envia na hora.
    A falha vai só para o log: a resposta já foi enviada.
    """
    app = current_app._get_current_object()
    if not app.config["PROCESSAR_EM_SEGUNDO_PLANO"]:
        _enviar_registrando_falha(app, destinatario, assunto, corpo)
        return
    threading.Thread(
        target=_enviar_registrando_falha, args=(app, destinatario, assunto, corpo), daemon=True
    ).start()


def _enviar_registrando_falha(app, destinatario, assunto, corpo):
    # A thread nova não herda o contexto da requisição: sem isso não há config.
    with app.app_context():
        try:
            enviar_email(destinatario, assunto, corpo)
        except Exception:
            app.logger.exception("Falha ao enviar e-mail")
