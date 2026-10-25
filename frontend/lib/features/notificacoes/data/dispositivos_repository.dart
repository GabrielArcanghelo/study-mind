import 'package:flutter/foundation.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';

/// Valores aceitos por `POST /dispositivos` em `plataforma`.
enum PlataformaDispositivo {
  android,
  ios,
  web;

  /// Plataforma em que o app está rodando. `null` em desktop: o back-end
  /// aceita `plataforma` ausente.
  static PlataformaDispositivo? atual() {
    if (kIsWeb) return PlataformaDispositivo.web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => PlataformaDispositivo.android,
      TargetPlatform.iOS => PlataformaDispositivo.ios,
      _ => null,
    };
  }
}

/// Único ponto que chama as rotas `/dispositivos` (token de push do aparelho).
class DispositivosRepository {
  DispositivosRepository(this._api);

  final ApiClient _api;

  /// Limite da coluna `dispositivos.token_fcm` no back-end.
  static const tamanhoMaximoToken = 255;

  /// Registra o token deste aparelho para o aluno logado. Idempotente: se o
  /// token já existe, passa a pertencer ao aluno atual (troca de conta).
  Future<void> registrar({
    required String tokenFcm,
    PlataformaDispositivo? plataforma,
  }) async {
    await _api.post(
      '/dispositivos',
      dados: {
        'token_fcm': tokenFcm,
        // `?`: o campo só entra no JSON quando não é nulo.
        'plataforma': ?plataforma?.name,
      },
    );
  }

  /// Remove o token do aparelho (ex.: antes do logout). Devolve `false` se o
  /// back-end já não o tinha (404), o que também deixa o estado desejado.
  Future<bool> remover(String tokenFcm) async {
    try {
      await _api.delete('/dispositivos', dados: {'token_fcm': tokenFcm});
      return true;
    } on ApiException catch (erro) {
      if (erro.statusCode == 404) return false;
      rethrow;
    }
  }
}
