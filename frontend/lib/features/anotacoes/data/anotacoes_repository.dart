import '../../../core/api/api_client.dart';
import 'models/anotacao.dart';

/// Único ponto que chama as rotas de anotações.
///
/// Criar e listar ficam sob `/materias/<id>/assuntos/<id>/anotacoes`;
/// detalhe, edição e exclusão usam `/anotacoes/<id>`.
class AnotacoesRepository {
  AnotacoesRepository(this._api);

  final ApiClient _api;

  String _base(int materiaId, int assuntoId) =>
      '/materias/$materiaId/assuntos/$assuntoId/anotacoes';

  Future<List<AnotacaoResumo>> listar({
    required int materiaId,
    required int assuntoId,
  }) async {
    final dados = await _api.get(_base(materiaId, assuntoId)) as List<dynamic>;
    return dados
        .map((item) => AnotacaoResumo.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Anotacao> buscar(int id) async {
    final dados = await _api.get('/anotacoes/$id') as Map<String, dynamic>;
    return Anotacao.fromJson(dados);
  }

  /// A resposta do POST não traz `atualizado_em`.
  Future<Anotacao> criar({
    required int materiaId,
    required int assuntoId,
    required String titulo,
    required String conteudo,
  }) async {
    final dados = await _api.post(
      _base(materiaId, assuntoId),
      dados: {'titulo': titulo.trim(), 'conteudo': conteudo.trim()},
    ) as Map<String, dynamic>;
    return Anotacao.fromJson(dados);
  }

  /// A resposta do PUT não traz `origem` nem `criado_em`.
  Future<Anotacao> atualizar({
    required int id,
    required String titulo,
    required String conteudo,
  }) async {
    final dados = await _api.put(
      '/anotacoes/$id',
      dados: {'titulo': titulo.trim(), 'conteudo': conteudo.trim()},
    ) as Map<String, dynamic>;
    return Anotacao.fromJson(dados);
  }

  Future<void> excluir(int id) => _api.delete('/anotacoes/$id');
}
