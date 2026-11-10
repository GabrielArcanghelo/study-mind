"""
Testes da inicialização do agendador (APScheduler) em `app/scheduler.py`.

Garante que com `--debug` (`FLASK_DEBUG=1` ou `app.debug=True`) o agendador
só inicia no processo filho do recarregador (`WERKZEUG_RUN_MAIN="true"`),
nunca no processo monitor.

Como rodar (dentro de backend/, com o venv ativo):
    python -m unittest tests.test_agendador -v
"""

import os
import unittest
from unittest.mock import MagicMock, patch

from flask import Flask

from app import scheduler


class IniciarAgendadorTest(unittest.TestCase):
    def setUp(self):
        scheduler._agendador = None

    def tearDown(self):
        scheduler._agendador = None

    def _app(self, debug=False, ativar=True):
        app = Flask(__name__)
        app.debug = debug
        app.config["ATIVAR_AGENDADOR"] = ativar
        return app

    def test_desativado_pela_config_nao_inicia(self):
        with patch.object(scheduler, "BackgroundScheduler") as mock_cls:
            scheduler.iniciar_agendador(self._app(ativar=False))
        mock_cls.assert_not_called()

    def test_processo_pai_do_flask_debug_via_variavel_de_ambiente_nao_inicia(self):
        # Na CLI (`flask --app run run --debug`), `app.debug` ainda é False
        # durante `create_app()`, mas `FLASK_DEBUG=1` já está no ambiente.
        with patch.dict(os.environ, {"FLASK_DEBUG": "1"}, clear=False):
            os.environ.pop("WERKZEUG_RUN_MAIN", None)
            with patch.object(scheduler, "BackgroundScheduler") as mock_cls:
                scheduler.iniciar_agendador(self._app(debug=False))
        mock_cls.assert_not_called()

    def test_processo_filho_do_flask_debug_inicia_uma_unica_vez(self):
        ambiente = {"FLASK_DEBUG": "1", "WERKZEUG_RUN_MAIN": "true"}
        with patch.dict(os.environ, ambiente, clear=False), \
                patch.object(scheduler, "BackgroundScheduler", return_value=MagicMock()) as mock_cls, \
                patch("builtins.print"):
            scheduler.iniciar_agendador(self._app(debug=False))
            scheduler.iniciar_agendador(self._app(debug=False))

        mock_cls.assert_called_once()
        mock_cls.return_value.start.assert_called_once()

    def test_producao_sem_debug_inicia_sem_werkzeug_run_main(self):
        with patch.dict(os.environ, {}, clear=False):
            os.environ.pop("FLASK_DEBUG", None)
            os.environ.pop("WERKZEUG_RUN_MAIN", None)
            with patch.object(scheduler, "BackgroundScheduler", return_value=MagicMock()) as mock_cls, \
                    patch("builtins.print"):
                scheduler.iniciar_agendador(self._app(debug=False))

        mock_cls.assert_called_once()


if __name__ == "__main__":
    unittest.main()
