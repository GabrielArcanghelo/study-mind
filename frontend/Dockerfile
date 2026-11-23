# =============================================================================
# Estágio 1: Compilação do Flutter Web
# =============================================================================
FROM ghcr.io/cirruslabs/flutter:stable AS build

# A imagem base vem em uma tag solta (detached HEAD) com Dart 3.12; buscamos
# apenas o último commit (--depth 1) da branch stable oficial (Flutter 3.47+ /
# Dart 3.13.5+) e baixamos só os artefatos de Web.
RUN git -C /sdks/flutter fetch --depth 1 origin stable \
    && git -C /sdks/flutter checkout -B stable FETCH_HEAD \
    && flutter precache --web

WORKDIR /app

# Baixa as dependências primeiro para aproveitar o cache do Docker.
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

# Copia o restante do código do front-end.
COPY . .

# Se web/firebase-config.js (ignorado pelo Git) não existir no ambiente de build,
# copia o arquivo de exemplo para a compilação e o carregamento funcionarem
# normalmente (sem Firebase configurado, o app roda sem push).
RUN if [ ! -f web/firebase-config.js ]; then \
        cp web/firebase-config.exemplo.js web/firebase-config.js; \
    fi

# URL da API embutida em tempo de compilação (padrão: http://localhost:5000).
ARG API_URL=http://localhost:5000
RUN flutter build web --release --dart-define=API_URL=${API_URL}

# =============================================================================
# Estágio 2: Servidor web leve (Nginx) para produção
# =============================================================================
FROM nginx:1.27-alpine

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/build/web /usr/share/nginx/html

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:80/ || exit 1
