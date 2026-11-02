import 'package:firebase_core/firebase_core.dart';

import 'firebase_config_stub.dart'
    if (dart.library.js_interop) 'firebase_config_web.dart';

/// Configuração do Firebase no web, lida de `web/firebase-config.js`.
class ConfigFirebaseWeb {
  const ConfigFirebaseWeb({required this.opcoes, required this.vapidKey});

  final FirebaseOptions opcoes;
  final String vapidKey;

  /// `null` se faltar algum dado obrigatório (ex.: o modelo sem preencher).
  static ConfigFirebaseWeb? deDados(Map<Object?, Object?>? dados) {
    final config = dados?['config'];
    final vapidKey = dados?['vapidKey'];
    if (config is! Map || vapidKey is! String || vapidKey.isEmpty) return null;

    String? texto(String chave) {
      final valor = config[chave];
      return valor is String && valor.isNotEmpty ? valor : null;
    }

    final apiKey = texto('apiKey');
    final appId = texto('appId');
    final remetente = texto('messagingSenderId');
    final projeto = texto('projectId');
    if (apiKey == null ||
        appId == null ||
        remetente == null ||
        projeto == null) {
      return null;
    }

    return ConfigFirebaseWeb(
      vapidKey: vapidKey,
      opcoes: FirebaseOptions(
        apiKey: apiKey,
        appId: appId,
        messagingSenderId: remetente,
        projectId: projeto,
        authDomain: texto('authDomain'),
        storageBucket: texto('storageBucket'),
        measurementId: texto('measurementId'),
      ),
    );
  }

  static ConfigFirebaseWeb? doNavegador() =>
      deDados(lerDadosFirebaseDoNavegador());
}
