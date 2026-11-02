import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../../core/config/firebase_config.dart';
import 'models/mensagem_push.dart';
import 'ponte_clique_push_stub.dart'
    if (dart.library.js_interop) 'ponte_clique_push_web.dart';

/// Permissão de notificações neste aparelho.
enum PermissaoPush {
  /// Sem Firebase configurado, ou navegador sem suporte.
  indisponivel,
  naoPerguntada,
  concedida,

  /// Recusada: o app não pode perguntar de novo, só orientar.
  negada,
}

/// O que o app usa do Firebase. Esta interface fina existe para os testes
/// simularem o Firebase, que não roda fora do aparelho ou do navegador.
abstract class ClienteFcm {
  Future<bool> disponivel();
  Future<PermissaoPush> permissao();
  Future<PermissaoPush> pedirPermissao();

  /// Atenção: se a permissão não existir, isto abre o pedido do navegador.
  Future<void> registrar();
  Future<void> desregistrar();

  /// Emite o Firebase Installation ID (FID) depois de cada registro.
  Stream<String> get aoRegistrar;

  /// Mensagens recebidas com o app aberto.
  Stream<MensagemPush> get mensagens;

  /// Toques na notificação com o app já em execução.
  Stream<MensagemPush> get aberturas;

  /// Toque que abriu o app fechado (no web, a Splash recebe pela URL).
  Future<MensagemPush?> aberturaInicial();
}

/// Sem `vapidKey`, fora do web (o Android não usa).
class ConfigPush {
  const ConfigPush({this.vapidKey});

  final String? vapidKey;
}

/// Inicializa o Firebase. `null` = sem push: o app funciona normalmente.
///
/// - Web: exige `web/firebase-config.js` preenchido.
/// - Android: exige `google-services.json`. Sem ele, a falha cai no `catch`.
Future<ConfigPush?> inicializarFirebase() async {
  try {
    if (kIsWeb) {
      final config = ConfigFirebaseWeb.doNavegador();
      if (config == null) return null;
      await Firebase.initializeApp(options: config.opcoes);
      if (!await FirebaseMessaging.instance.isSupported()) return null;
      return ConfigPush(vapidKey: config.vapidKey);
    }
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    await Firebase.initializeApp();
    return const ConfigPush();
  } on Object {
    return null;
  }
}

class ClienteFcmFirebase implements ClienteFcm {
  ClienteFcmFirebase(this._config);

  final Future<ConfigPush?> _config;

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  static PermissaoPush _converter(NotificationSettings ajustes) =>
      switch (ajustes.authorizationStatus) {
        AuthorizationStatus.authorized ||
        AuthorizationStatus.provisional => PermissaoPush.concedida,
        AuthorizationStatus.denied ||
        AuthorizationStatus.deniedPermanently => PermissaoPush.negada,
        AuthorizationStatus.notDetermined => PermissaoPush.naoPerguntada,
      };

  static MensagemPush _mensagem(RemoteMessage mensagem) =>
      MensagemPush.deDados(mensagem.data);

  @override
  Future<bool> disponivel() async => await _config != null;

  @override
  Future<PermissaoPush> permissao() async =>
      _converter(await _fcm.getNotificationSettings());

  @override
  Future<PermissaoPush> pedirPermissao() async =>
      _converter(await _fcm.requestPermission());

  @override
  Future<void> registrar() async =>
      _fcm.register(vapidKey: (await _config)?.vapidKey);

  @override
  Future<void> desregistrar() => _fcm.unregister();

  @override
  Stream<String> get aoRegistrar => _fcm.onRegistered;

  @override
  Stream<MensagemPush> get mensagens =>
      FirebaseMessaging.onMessage.map(_mensagem);

  @override
  Stream<MensagemPush> get aberturas => kIsWeb
      ? cliquesDoServiceWorker()
      : FirebaseMessaging.onMessageOpenedApp.map(_mensagem);

  @override
  Future<MensagemPush?> aberturaInicial() async {
    final mensagem = await _fcm.getInitialMessage();
    return mensagem == null ? null : _mensagem(mensagem);
  }
}
