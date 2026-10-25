import 'package:flutter/foundation.dart';

/// Configurações que mudam conforme o ambiente em que o app roda.
///
/// A URL da API pode ser informada na execução:
/// `flutter run --dart-define=API_URL=http://192.168.0.10:5000`
/// Sem o parâmetro, usa um padrão que funciona no navegador e no emulador.
abstract final class Ambiente {
  static const String _apiUrlInformada = String.fromEnvironment('API_URL');

  static String get apiUrl {
    if (_apiUrlInformada.isNotEmpty) return _apiUrlInformada;
    // No emulador Android, "localhost" é o próprio emulador; 10.0.2.2 aponta
    // para a máquina onde o Flask está rodando.
    return kIsWeb ? 'http://localhost:5000' : 'http://10.0.2.2:5000';
  }
}
