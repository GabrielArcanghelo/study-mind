import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/theme/dificuldade.dart';
import '../../../core/utils/banca.dart';
import '../../../core/utils/cronometro_pausavel.dart';
import '../../../shared/providers/acao_controller.dart';
import '../../../shared/providers/relogio_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../materias/data/models/assunto.dart';
import '../data/models/questionario.dart';
import '../data/models/questionario_resumo.dart';
import '../data/models/resultado_questionario.dart';
import '../data/questionarios_repository.dart';

final questionariosRepositoryProvider = Provider<QuestionariosRepository>(
  (ref) => QuestionariosRepository(ref.watch(apiClientProvider)),
);

// Sem retry automático (ver `materias_provider.dart`).
Duration? _semRetry(int tentativa, Object erro) => null;

/// Questionários (só resumos) de um assunto.
final listaQuestionariosProvider = FutureProvider.autoDispose
    .family<List<QuestionarioResumo>, AssuntoRef>(
      (ref, assunto) => ref
          .watch(questionariosRepositoryProvider)
          .listar(materiaId: assunto.materiaId, assuntoId: assunto.assuntoId),
      retry: _semRetry,
    );

/// Questionário com as questões (sem gabarito), para responder.
final questionarioProvider = FutureProvider.autoDispose
    .family<Questionario, int>(
      (ref, id) => ref.watch(questionariosRepositoryProvider).buscar(id),
      retry: _semRetry,
    );

/// Gerar questionário com IA.
final gerarQuestionarioControllerProvider =
    NotifierProvider.autoDispose<GerarQuestionarioController, AsyncValue<void>>(
      GerarQuestionarioController.new,
    );

class GerarQuestionarioController extends AcaoController {
  /// Devolve o questionário criado, ou `null` se deu erro
  /// (o erro fica no estado do provider).
  Future<Questionario?> gerar({
    required AssuntoRef assunto,
    required int quantidade,
    Dificuldade dificuldade = Dificuldade.padrao,
    EstiloBanca estilo = EstiloBanca.generico,
  }) async {
    Questionario? criado;
    await executar(() async {
      try {
        criado = await ref
            .read(questionariosRepositoryProvider)
            .gerar(
              materiaId: assunto.materiaId,
              assuntoId: assunto.assuntoId,
              quantidade: quantidade,
              dificuldade: dificuldade,
              estilo: estilo,
            );
      } finally {
        // Também no erro: no tempo esgotado o back-end pode ter salvo mesmo assim.
        if (ref.mounted) ref.invalidate(listaQuestionariosProvider(assunto));
      }
    });
    return criado;
  }
}

/// Estado da resolução de um questionário: as escolhas do aluno e, depois
/// de enviar, a correção.
class EstadoResolucao {
  const EstadoResolucao({
    this.escolhas = const {},
    this.resultado,
    this.enviando = false,
    this.erroEnvio,
  });

  /// id da questão → texto da alternativa escolhida.
  final Map<int, String> escolhas;

  /// `null` enquanto o aluno ainda está respondendo.
  final ResultadoQuestionario? resultado;
  final bool enviando;
  final Object? erroEnvio;

  bool get corrigido => resultado != null;
}

/// Resolução de um questionário (argumento: id do questionário).
///
/// Nada aqui é salvo: ao sair da tela ou recarregar a página o resultado
/// some, pois não há histórico de tentativas no MVP.
final resolucaoQuestionarioProvider = NotifierProvider.autoDispose
    .family<ResolucaoQuestionarioController, EstadoResolucao, int>(
      ResolucaoQuestionarioController.new,
    );

class ResolucaoQuestionarioController extends Notifier<EstadoResolucao> {
  ResolucaoQuestionarioController(this.idQuestionario);

  final int idQuestionario;

  /// Tempo em foco de cada questão até a última escolha de alternativa
  /// (enviado como `tempo_resposta_segundos`). `late`: criado na primeira
  /// leitura, quando o `ref` já existe.
  late final _cronometro = CronometroPausavel(
    relogio: ref.read(relogioProvider),
  );

  @override
  EstadoResolucao build() => const EstadoResolucao();

  /// A tela avisa qual questão está em foco enquanto o aluno rola a lista.
  void focar(int idQuestao) {
    if (!state.corrigido) _cronometro.focar(idQuestao);
  }

  /// App em segundo plano ou aba oculta: não conta como tempo na questão.
  void pausar() => _cronometro.pausar();

  void retomar() => _cronometro.retomar();

  void escolher(int idQuestao, String alternativa) {
    if (state.corrigido || state.enviando) return;
    // Tocar de novo na mesma alternativa não é uma escolha nova.
    if (state.escolhas[idQuestao] == alternativa) return;
    _cronometro.marcar(idQuestao);
    state = EstadoResolucao(
      escolhas: {...state.escolhas, idQuestao: alternativa},
    );
  }

  Future<void> enviar(Questionario questionario) async {
    if (state.corrigido || state.enviando || state.escolhas.isEmpty) return;
    final escolhas = state.escolhas;

    state = EstadoResolucao(escolhas: escolhas, enviando: true);
    try {
      final resultado = await ref
          .read(questionariosRepositoryProvider)
          .responder(
            questionario: questionario,
            escolhas: escolhas,
            tempos: {
              for (final id in escolhas.keys)
                id: ?_cronometro.segundosAteMarca(id),
            },
          );
      if (ref.mounted) {
        ref.invalidate(dashboardProvider);
        state = EstadoResolucao(escolhas: escolhas, resultado: resultado);
      }
    } on Object catch (erro) {
      if (ref.mounted) {
        state = EstadoResolucao(escolhas: escolhas, erroEnvio: erro);
      }
    }
  }

  /// Limpa escolhas e resultado: o mesmo questionário pode ser feito de novo
  /// (cada envio vira uma nova tentativa no back-end).
  void refazer() {
    _cronometro.zerar();
    state = const EstadoResolucao();
  }
}
