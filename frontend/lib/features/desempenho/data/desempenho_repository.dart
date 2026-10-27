import '../../../core/api/api_client.dart';
import 'models/desempenho.dart';
import 'models/filtro_desempenho.dart';

/// Único ponto que chama `GET /desempenho`. Os filtros vão na query com os
/// mesmos nomes da URL do app; os cálculos são todos do back-end.
class DesempenhoRepository {
  DesempenhoRepository(this._api);

  final ApiClient _api;

  Future<Desempenho> obter(FiltroDesempenho filtro) async {
    final dados =
        await _api.get('/desempenho', parametros: filtro.paraQuery())
            as Map<String, dynamic>;
    return Desempenho.fromJson(dados);
  }
}
