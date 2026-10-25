import '../../../core/api/api_client.dart';
import 'models/metas.dart';

/// Único ponto que chama a rota de metas.
///
/// A leitura vem junto com `GET /dashboard`, por isso `GET /metas` não é
/// usado no app (mesma decisão do `/sequencia`).
class MetasRepository {
  MetasRepository(this._api);

  final ApiClient _api;

  /// Envia as duas metas: `null` remove a meta daquele período.
  Future<ProgressoMetas> salvar({
    required int? diaria,
    required int? semanal,
  }) async {
    final dados = await _api.put(
      '/metas',
      dados: {'meta_diaria_minutos': diaria, 'meta_semanal_minutos': semanal},
    ) as Map<String, dynamic>;
    return ProgressoMetas.fromJson(dados);
  }
}
