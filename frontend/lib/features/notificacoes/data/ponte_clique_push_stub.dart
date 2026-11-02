import 'models/mensagem_push.dart';

/// Fora do navegador não há service worker: nenhum clique chega por aqui.
Stream<MensagemPush> cliquesDoServiceWorker() => const Stream.empty();
