import '../../../core/api/api_client.dart';
import 'models/notificacao.dart';

/// Único ponto que chama as rotas `/notificacoes`.
class NotificacoesRepository {
  NotificacoesRepository(this._api);

  final ApiClient _api;

  /// As 50 mais recentes, da mais nova para a mais antiga (sem paginação).
  Future<List<Notificacao>> listar() async {
    final dados = await _api.get('/notificacoes') as List<dynamic>;
    return dados
        .map((item) => Notificacao.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Marca como lidas as notificações de [ids] e devolve quantas mudaram.
  ///
  /// Sempre ids explícitos (o back-end não tem "marcar todas"): assim uma
  /// notificação que chegou depois de a lista ser carregada nunca é marcada
  /// sem o aluno tê-la visto.
  Future<int> marcarComoLidas(List<int> ids) async {
    if (ids.isEmpty) return 0;
    final dados = await _api.post(
      '/notificacoes/lidas',
      dados: {'ids': ids},
    ) as Map<String, dynamic>;
    return dados['marcadas'] as int;
  }
}
