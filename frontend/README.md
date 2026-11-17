# Study Mind: front-end

App Flutter (web e Android) do Study Mind. A API fica em `../backend`.

## Rodar

```
flutter pub get
flutter run -d chrome
```

Por padrão o app escolhe a URL da API conforme o ambiente (`lib/core/config/api_config.dart`). Para apontar para outra URL, use `--dart-define=API_URL=...`:

| Ambiente | URL padrão | Observação |
|---|---|---|
| Flutter Web | `http://localhost:5000` | Padrão no navegador |
| Emulador Android | `http://10.0.2.2:5000` | Aponta para o `localhost` da máquina hospedeira |
| Celular físico | IP da máquina na rede local | Passe `--dart-define=API_URL=http://<IP>:5000` (Flask em `0.0.0.0`) |

## Push no web

O app funciona sem esta configuração, só não recebe push.

1. Copie `web/firebase-config.exemplo.js` para `web/firebase-config.js` (fora do
   Git) e preencha com os dados do app Web e a chave VAPID do Console do Firebase.
2. No back-end, use `PUSH_MODO=fcm` e `FIREBASE_CREDENCIAIS` (veja `../backend/README.md`).
3. Rode com **porta fixa** e abra `http://localhost:8080` no navegador:

   ```
   flutter run -d web-server --web-port=8080
   ```

Cada porta é uma origem diferente, com permissão, service worker e registro
próprios. Por isso `flutter run -d chrome`, que sorteia a porta e abre um perfil
temporário, não serve para testar push.

Para testar push com **todas as abas fechadas**, sirva o build compilado (o
`flutter run` encerra o servidor quando a última aba fecha):

```
flutter build web
python -m http.server 8080 --directory build/web
```

## Push no Android

1. No Console do Firebase, adicione um app Android com o pacote `br.com.studymind.study_mind` e baixe o `google-services.json` para `android/app/` (fora do Git). Sem ele, o app ainda compila e funciona sem push.
2. Suba o back-end na rede local (`flask --app run run --debug --host 0.0.0.0`, com `PUSH_MODO=fcm`) e rode no celular conectado por USB:

   ```
   flutter run -d <id-do-celular> --dart-define=API_URL=http://<IP-do-PC>:5000
   ```

   Ou gere o APK de debug (`flutter build apk --debug --dart-define=API_URL=http://<IP-do-PC>:5000`) em `build/app/outputs/flutter-apk/app-debug.apk` e instale no aparelho.

## Validar

```
flutter analyze
flutter test
```
