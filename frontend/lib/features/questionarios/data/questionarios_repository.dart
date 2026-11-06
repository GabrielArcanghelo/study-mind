import '../../../core/api/api_client.dart';
import '../../../core/theme/dificuldade.dart';
import '../../../core/utils/banca.dart';
import 'models/questionario.dart';
import 'models/questionario_resumo.dart';
import 'models/resultado_questionario.dart';

/// Único ponto que chama as rotas de questionários.
///
/// Listar e gerar ficam sob `/materias/<id>/assuntos/<id>/questionarios`;
/// detalhe e resposta usam `/questionarios/<id>`.
class QuestionariosRepository {
  QuestionariosRepository(this._api);

  final ApiClient _api;

  static const quantidadeMaxima = 20;

  String _base(int materiaId, int assuntoId) =>
      '/materias/$materiaId/assuntos/$assuntoId/questionarios';

  Future<List<QuestionarioResumo>> listar({
    required int materiaId,
    required int assuntoId,
  }) async {
    final dados = await _api.get(_base(materiaId, assuntoId)) as List<dynamic>;
    return dados
        .map(
          (item) => QuestionarioResumo.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  /// Gera com IA. Pode vir com menos questões que [quantidade], ou nenhuma:
  /// o back-end descarta o que a IA devolver malformado ou fora do formato
  /// da banca. Sem [estilo], o questionário é genérico (4 alternativas).
  Future<Questionario> gerar({
    required int materiaId,
    required int assuntoId,
    required int quantidade,
    Dificuldade dificuldade = Dificuldade.padrao,
    EstiloBanca estilo = EstiloBanca.generico,
  }) async {
    final dados = await _api.post(
      '${_base(materiaId, assuntoId)}/gerar',
      dados: {
        'quantidade': quantidade,
        'dificuldade': dificuldade.valorApi,
        ...estilo.paraApi(),
      },
      rotaDeIa: true,
    ) as Map<String, dynamic>;
    return Questionario.fromJson(dados);
  }

  Future<Questionario> buscar(int id) async {
    final dados = await _api.get('/questionarios/$id') as Map<String, dynamic>;
    return Questionario.fromJson(dados);
  }

  /// Envia **uma entrada por questão** do questionário, na ordem dele.
  ///
  /// Questões sem escolha vão com `alternativa_selecionada: null`: contam
  /// como erradas, mas assim o back-end devolve o gabarito e a explicação de
  /// todas. E como cada questão aparece uma única vez, nunca há id repetido
  /// (que o back-end recusa com 400).
  ///
  /// [tempos] (id da questão → segundos) vai como `tempo_resposta_segundos`
  /// só nas questões que têm tempo.
  Future<ResultadoQuestionario> responder({
    required Questionario questionario,
    required Map<int, String> escolhas,
    Map<int, int> tempos = const {},
  }) async {
    final dados = await _api.post(
      '/questionarios/${questionario.id}/responder',
      dados: {
        'respostas': [
          for (final questao in questionario.questoes)
            {
              'id_questao': questao.id,
              'alternativa_selecionada': escolhas[questao.id],
              'tempo_resposta_segundos': ?tempos[questao.id],
            },
        ],
      },
    ) as Map<String, dynamic>;
    return ResultadoQuestionario.fromJson(dados);
  }
}
