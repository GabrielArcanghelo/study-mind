"""
Agendador de tarefas em segundo plano (APScheduler).

Roda dentro do próprio processo do Flask e dispara os jobs de notificação em
intervalos fixos. Cada job abre seu próprio app_context, porque roda numa thread
separada, fora de uma requisição.
"""

import os

from apscheduler.schedulers.background import BackgroundScheduler
from flask.helpers import get_debug_flag

from .services import notificacao_service as svc

_agendador = None


def _executar(app, funcao):
    """Executa um job dentro do contexto do Flask e nunca deixa uma falha derrubar o agendador."""
    def _rodar():
        with app.app_context():
            try:
                funcao()
            except Exception as exc:  # noqa: BLE001
                from .extensions import db
                db.session.rollback()
                print(f"[AGENDADOR] erro em {funcao.__name__}: {exc}", flush=True)
    return _rodar


def iniciar_agendador(app):
    global _agendador

    if not app.config.get("ATIVAR_AGENDADOR", True):
        return

    # Com `flask run --debug` (ou `python run.py`) o Flask sobe DOIS processos:
    # o monitor de arquivos e o servidor de verdade. `app.debug` ainda é False
    # durante `create_app()`, porque a CLI só liga o debug depois que a fábrica
    # retorna; por isso lemos também `get_debug_flag()` (`FLASK_DEBUG`).
    # `WERKZEUG_RUN_MAIN` só existe no processo filho (o servidor real).
    em_debug = app.debug or get_debug_flag()
    if em_debug and os.environ.get("WERKZEUG_RUN_MAIN") != "true":
        return

    if _agendador is not None:
        return

    _agendador = BackgroundScheduler()
    _agendador.add_job(_executar(app, svc.job_lembretes_sessao), "interval", minutes=1, id="lembretes")
    _agendador.add_job(_executar(app, svc.job_sessoes_atrasadas_e_perdidas), "interval", minutes=1, id="atrasadas")
    # Sequência e meta diária num job só, para a ordem entre os dois ser garantida.
    _agendador.add_job(_executar(app, svc.job_avisos_da_noite), "interval", minutes=15, id="noite")
    _agendador.add_job(_executar(app, svc.job_meta_semanal), "interval", minutes=15, id="meta_semanal")
    _agendador.start()
    print("[AGENDADOR] iniciado", flush=True)