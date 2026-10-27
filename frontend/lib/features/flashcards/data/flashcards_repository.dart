import '../../../core/api/api_client.dart';
import '../../../core/theme/dificuldade.dart';
import 'models/cartao_revisao.dart';
import 'models/flashcard.dart';
import 'models/qualidade_revisao.dart';
import 'models/resultado_revisao.dart';

/// Único ponto que chama as rotas de flashcards.
///
/// Listar e gerar ficam sob `/materias/<id>/assuntos/<id>/flashcards`;
/// a fila do dia e a revisão usam `/flashcards`.
class FlashcardsRepository {
  FlashcardsRepository(this._api);

  final ApiClient _api;

  static const quantidadeMaxima = 30;

  String _base(int materiaId, int assuntoId) =>
      '/materias/$materiaId/assuntos/$assuntoId/flashcards';

  Future<List<Flashcard>> listar({
    required int materiaId,
    required int assuntoId,
  }) async {
    final dados = await _api.get(_base(materiaId, assuntoId)) as List<dynamic>;
    return _flashcards(dados);
  }

  /// Gera com IA. A lista pode ter menos itens que [quantidade] (ou nenhum):
  /// o back-end descarta o que a IA devolver malformado.
  Future<List<Flashcard>> gerar({
    required int materiaId,
    required int assuntoId,
    required int quantidade,
    Dificuldade dificuldade = Dificuldade.padrao,
  }) async {
    final dados = await _api.post(
      '${_base(materiaId, assuntoId)}/gerar',
      dados: {'quantidade': quantidade, 'dificuldade': dificuldade.valorApi},
      rotaDeIa: true,
    ) as List<dynamic>;
    return _flashcards(dados);
  }

  /// Cards de todos os assuntos com revisão para hoje ou atrasada.
  Future<List<CartaoRevisao>> filaRevisao() async {
    final dados = await _api.get('/flashcards/revisao') as List<dynamic>;
    return dados
        .map((item) => CartaoRevisao.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ResultadoRevisao> revisar({
    required int id,
    required QualidadeRevisao qualidade,
    int? tempoRespostaSegundos,
  }) async {
    final dados = await _api.post(
      '/flashcards/$id/revisar',
      dados: {
        'qualidade': qualidade.valor,
        // `?`: o campo só entra no JSON quando não é nulo.
        'tempo_resposta_segundos': ?tempoRespostaSegundos,
      },
    ) as Map<String, dynamic>;
    return ResultadoRevisao.fromJson(dados);
  }

  List<Flashcard> _flashcards(List<dynamic> dados) => dados
      .map((item) => Flashcard.fromJson(item as Map<String, dynamic>))
      .toList();
}
