import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'models/mensagem_push.dart';

/// Marca as mensagens de `firebase-messaging-sw.js`. O SDK do Firebase usa o
/// mesmo canal, então as dele precisam ser ignoradas.
const _origemDoClique = 'study_mind_push';

/// Toques na notificação com uma aba já aberta. O `firebase_messaging` não
/// oferece `onMessageOpenedApp` no web, por isso esta ponte própria.
Stream<MensagemPush> cliquesDoServiceWorker() {
  final cliques = StreamController<MensagemPush>.broadcast();
  web.window.navigator.serviceWorker.addEventListener(
    'message',
    ((web.MessageEvent evento) {
      final dados = evento.data?.dartify();
      if (dados is Map<Object?, Object?> &&
          dados['origem'] == _origemDoClique) {
        cliques.add(MensagemPush.deDados(dados));
      }
    }).toJS,
  );
  return cliques.stream;
}
