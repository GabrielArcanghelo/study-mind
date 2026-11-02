"""
Mede o envio real do e-mail de "esqueci a senha" contra o RNF10 (até 4 s).

Como rodar (dentro de backend/, com o venv ativo e EMAIL_MODO=smtp no .env):
    python -m scripts.medir_envio_email email-de-uma-conta-de-teste@exemplo.com

Mede solicitar_codigo, a função real: inclui o hash do código, a gravação no
banco e o SMTP, porque o RNF10 fala em "processamento e envio". O tempo termina
quando o Gmail aceita a mensagem; a chegada na caixa de entrada depende dele.

Atenção: cada rodada troca o código de redefinição da conta usada. Só o último
e-mail recebido vale. As credenciais e o código nunca aparecem na saída.
"""

import os
import statistics
import sys
import time
from unittest.mock import patch

# Antes de importar a config: o load_dotenv não sobrescreve o que já existe, e
# este script não pode disparar os jobs de notificação.
os.environ["ATIVAR_AGENDADOR"] = "0"

from app import create_app  # noqa: E402
from app.config import Config  # noqa: E402
from app.models import Usuario  # noqa: E402
from app.services import email_service  # noqa: E402
from app.services.redefinicao_senha_service import solicitar_codigo  # noqa: E402

RODADAS = 3
INTERVALO_SEGUNDOS = 61  # limite do back-end: 1 código por minuto por conta
LIMITE_RNF10_SEGUNDOS = 4


def _definido(valor):
    return "sim" if valor else "não"


def _conferir_config():
    print(f"EMAIL_MODO = {Config.EMAIL_MODO}")
    print(f"SMTP_USUARIO definido: {_definido(Config.SMTP_USUARIO)}")
    print(f"SMTP_SENHA definido: {_definido(Config.SMTP_SENHA)}")
    print(f"EMAIL_REMETENTE definido: {_definido(Config.EMAIL_REMETENTE)}")
    # No modo simulado o código seria impresso no terminal.
    return Config.EMAIL_MODO == "smtp" and Config.SMTP_USUARIO and Config.SMTP_SENHA


def _medir_rodada(email):
    """Devolve os segundos da rodada, ou None se nenhum e-mail saiu (limite de 1 por minuto)."""
    enviar_real = email_service.enviar_email
    enviou = []

    def enviar_e_marcar(*args, **kwargs):
        enviar_real(*args, **kwargs)
        enviou.append(True)

    with patch.object(email_service, "enviar_email", enviar_e_marcar):
        inicio = time.perf_counter()
        solicitar_codigo(email)
        duracao = time.perf_counter() - inicio
    return duracao if enviou else None


def main():
    if len(sys.argv) != 2:
        print("Uso: python -m scripts.medir_envio_email <email-da-conta-de-teste>")
        return 2
    email = sys.argv[1]

    if not _conferir_config():
        print("Configure EMAIL_MODO=smtp, SMTP_USUARIO e SMTP_SENHA no .env.")
        return 2

    with create_app(Config).app_context():
        if Usuario.query.filter_by(email=email).first() is None:
            print("Não existe conta com esse e-mail: nada seria enviado.")
            return 2

        tempos = []
        falhas = 0
        for rodada in range(1, RODADAS + 1):
            if rodada > 1:
                print(f"Aguardando {INTERVALO_SEGUNDOS} s (limite de 1 código por minuto)...", flush=True)
                time.sleep(INTERVALO_SEGUNDOS)
            try:
                duracao = _medir_rodada(email)
            except email_service.ErroEnvioEmail as exc:
                # Só o tipo da causa: o texto do SMTP pode citar o endereço.
                falhas += 1
                print(f"Rodada {rodada}: FALHOU ({type(exc.__cause__).__name__})", flush=True)
                continue
            if duracao is None:
                # Medir isto daria um tempo falso, porque nada foi enviado.
                print(f"Rodada {rodada}: não enviada (a conta pediu um código há menos de 1 minuto).")
                continue
            tempos.append(duracao)
            print(f"Rodada {rodada}: {duracao:.2f} s", flush=True)

    if not tempos and not falhas:
        print("Nenhum envio medido. Espere 1 minuto e rode de novo.")
        return 1

    print(f"\nEnvios medidos: {len(tempos)} | Falhas: {falhas}")
    aprovado = not falhas
    if tempos:
        maior = max(tempos)
        aprovado = aprovado and maior <= LIMITE_RNF10_SEGUNDOS
        print(f"Mediana: {statistics.median(tempos):.2f} s | Maior: {maior:.2f} s")
    print(f"RNF10 (até {LIMITE_RNF10_SEGUNDOS} s): {'APROVADO' if aprovado else 'REPROVADO'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
