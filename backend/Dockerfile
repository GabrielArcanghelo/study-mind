FROM python:3.12-slim

# Impede criação de arquivos .pyc e força saída imediata nos logs do container.
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Instala primeiro as dependências para aproveitar o cache de camadas do Docker.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copia o código da aplicação (o .dockerignore exclui venv, .env e segredos).
COPY . .

# Cria usuário sem privilégios de root e pasta para montagem de credenciais FCM.
RUN useradd --create-home --shell /bin/bash usuarioapp \
    && mkdir -p /app/segredos \
    && chown -R usuarioapp:usuarioapp /app

USER usuarioapp

EXPOSE 5000

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:5000/saude', timeout=3)" || exit 1

# 1 worker e 4 threads: atende requisições simultâneas sem duplicar o APScheduler
# nem dividir a memória do Flask-Limiter. Timeout de 130 s cobre o orçamento de
# 100 s da leitura de PDF pela IA (Bloco 17).
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "1", "--threads", "4", "--timeout", "130", "run:app"]
