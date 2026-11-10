import os

from app import create_app

if __name__ == "__main__":
    # Garante que `get_debug_flag()` já seja True dentro de `create_app()`
    # quando iniciado via `python run.py`, evitando agendador duplicado.
    os.environ.setdefault("FLASK_DEBUG", "1")

app = create_app()

if __name__ == "__main__":
    app.run(debug=True)
