import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/config/firebase_config.dart';

Map<Object?, Object?> _dados({String vapidKey = 'chave-vapid'}) => {
  'config': {
    'apiKey': 'api',
    'authDomain': 'dominio',
    'projectId': 'projeto',
    'storageBucket': 'balde',
    'messagingSenderId': '123',
    'appId': '1:123:web:abc',
    'measurementId': '',
  },
  'vapidKey': vapidKey,
};

void main() {
  test('lê a configuração preenchida', () {
    final config = ConfigFirebaseWeb.deDados(_dados())!;

    expect(config.vapidKey, 'chave-vapid');
    expect(config.opcoes.projectId, 'projeto');
    expect(config.opcoes.appId, '1:123:web:abc');
    expect(config.opcoes.measurementId, isNull); // opcional, veio vazio
  });

  test('sem o arquivo, ou com o modelo sem preencher, não há Firebase', () {
    expect(ConfigFirebaseWeb.deDados(null), isNull);
    expect(ConfigFirebaseWeb.deDados(_dados(vapidKey: '')), isNull);
    expect(
      ConfigFirebaseWeb.deDados({
        'config': {
          'apiKey': '',
          'projectId': '',
          'messagingSenderId': '',
          'appId': '',
        },
        'vapidKey': 'chave',
      }),
      isNull,
    );
  });

  test('fora do navegador não há configuração', () {
    expect(ConfigFirebaseWeb.doNavegador(), isNull);
  });
}
