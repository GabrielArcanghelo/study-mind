import '../../../core/api/api_client.dart';
import 'models/dominio.dart';

/// Único ponto que chama a rota do dashboard.
///
/// `GET /dashboard` já traz a sequência junto com o domínio, por isso
/// `GET /sequencia` não é usado no app.
class DashboardRepository {
  DashboardRepository(this._api);

  final ApiClient _api;

  Future<Dashboard> obter() async {
    final dados = await _api.get('/dashboard') as Map<String, dynamic>;
    return Dashboard.fromJson(dados);
  }
}
