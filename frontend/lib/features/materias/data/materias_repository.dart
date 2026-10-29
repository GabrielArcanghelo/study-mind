import '../../../core/api/api_client.dart';
import 'models/assunto.dart';
import 'models/materia.dart';
import 'models/sugestao_assunto.dart';

/// Único ponto que chama as rotas `/materias` e `/materias/<id>/assuntos`.
///
/// Não captura erros: a [ApiException] sobe até o provider, que a repassa
/// para a tela.
class MateriasRepository {
  MateriasRepository(this._api);

  final ApiClient _api;

  // ---- Matérias ------------------------------------------------------------

  Future<List<Materia>> listarMaterias() async {
    final dados = await _api.get('/materias') as List<dynamic>;
    return dados
        .map((item) => Materia.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Materia> buscarMateria(int id) async {
    final dados = await _api.get('/materias/$id') as Map<String, dynamic>;
    return Materia.fromJson(dados);
  }

  Future<Materia> criarMateria({required String nome, String? cor}) async {
    final dados = await _api.post(
      '/materias',
      dados: {'nome': nome.trim(), 'cor': cor},
    ) as Map<String, dynamic>;
    return Materia.fromJson(dados);
  }

  /// O PUT do back-end é parcial (altera só as chaves enviadas). Enviamos
  /// sempre `nome` e `cor`: `cor: null` é como se remove a cor.
  Future<Materia> atualizarMateria({
    required int id,
    required String nome,
    String? cor,
  }) async {
    final dados = await _api.put(
      '/materias/$id',
      dados: {'nome': nome.trim(), 'cor': cor},
    ) as Map<String, dynamic>;
    return Materia.fromJson(dados);
  }

  /// Responde 204 sem corpo. O back-end apaga também os assuntos da matéria.
  Future<void> excluirMateria(int id) => _api.delete('/materias/$id');

  // ---- Assuntos ------------------------------------------------------------

  Future<List<Assunto>> listarAssuntos(int materiaId) async {
    final dados =
        await _api.get('/materias/$materiaId/assuntos') as List<dynamic>;
    return dados
        .map((item) => Assunto.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Assunto> criarAssunto({
    required int materiaId,
    required String nome,
    String? descricao,
  }) async {
    final dados = await _api.post(
      '/materias/$materiaId/assuntos',
      dados: {'nome': nome.trim(), 'descricao': _textoOuNulo(descricao)},
    ) as Map<String, dynamic>;
    return Assunto.fromJson(dados);
  }

  Future<Assunto> atualizarAssunto({
    required int materiaId,
    required int id,
    required String nome,
    String? descricao,
  }) async {
    final dados = await _api.put(
      '/materias/$materiaId/assuntos/$id',
      dados: {'nome': nome.trim(), 'descricao': _textoOuNulo(descricao)},
    ) as Map<String, dynamic>;
    return Assunto.fromJson(dados);
  }

  Future<void> excluirAssunto({required int materiaId, required int id}) =>
      _api.delete('/materias/$materiaId/assuntos/$id');

  // ---- PDF → assuntos ------------------------------------------------------

  /// Envia o PDF para a IA sugerir assuntos. Nada é salvo no servidor.
  ///
  /// Erros esperados: 400 (não é PDF, vazio, com senha, ilegível), 413
  /// (mais de 10 MB), 422 (nenhum assunto), 429 (limite diário) e 502 (IA).
  Future<List<SugestaoAssunto>> sugerirAssuntosDePdf({
    required int materiaId,
    required List<int> bytes,
    required String nomeArquivo,
  }) async {
    final dados =
        await _api.enviarArquivo(
              '/materias/$materiaId/assuntos/sugerir-pdf',
              campo: 'arquivo',
              bytes: bytes,
              nomeArquivo: nomeArquivo,
              tipo: 'application/pdf',
              rotaDeIa: true,
            )
            as Map<String, dynamic>;
    return (dados['sugestoes'] as List<dynamic>)
        .map((item) => SugestaoAssunto.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Cria os assuntos confirmados numa única transação: ou todos, ou nenhum
  /// (item inválido → 400; nome repetido → 409).
  Future<List<Assunto>> criarAssuntosEmLote({
    required int materiaId,
    required List<SugestaoAssunto> assuntos,
  }) async {
    final dados =
        await _api.post(
              '/materias/$materiaId/assuntos/lote',
              dados: {
                'assuntos': [for (final a in assuntos) a.toJsonLote()],
              },
            )
            as List<dynamic>;
    return dados
        .map((item) => Assunto.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Texto vazio vira `null`, que é como o back-end guarda "sem descrição".
  String? _textoOuNulo(String? texto) {
    final limpo = texto?.trim();
    return (limpo == null || limpo.isEmpty) ? null : limpo;
  }
}
