# Study Mind: front-end

App Flutter (web e Android) do Study Mind. A API fica em `../backend`.

## Rodar

```
flutter pub get
flutter run -d chrome
```

Por padrão o app usa `http://localhost:5000` no web. Para outra URL, use
`--dart-define=API_URL=...`.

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

O push no Android ainda não foi configurado (veja `../PENDENCIAS.md`).

## Validar

```
flutter analyze
flutter test
```
