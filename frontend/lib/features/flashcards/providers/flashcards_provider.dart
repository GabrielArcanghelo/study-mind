import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/theme/dificuldade.dart';
import '../../../core/utils/cronometro_pausavel.dart';
import '../../../shared/providers/acao_controller.dart';
import '../../../shared/providers/relogio_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../materias/data/models/assunto.dart';
import '../data/flashcards_repository.dart';
import '../data/models/cartao_revisao.dart';
import '../data/models/flashcard.dart';
import '../data/models/qualidade_revisao.dart';

final flashcardsRepositoryProvider = Provider<FlashcardsRepository>(
  (ref) => FlashcardsRepository(ref.watch(apiClientProvider)),
);

// Sem retry automático (ver `materias_provider.dart`).
Duration? _semRetry(int tentativa, Object erro) => null;

/// Flashcards de um assunto.
final listaFlashcardsProvider = FutureProvider.autoDispose
    .family<List<Flashcard>, AssuntoRef>(
      (ref, assunto) => ref
          .watch(flashcardsRepositoryProvider)
          .listar(materiaId: assunto.materiaId, assuntoId: assunto.assuntoId),
      retry: _semRetry,
    );

/// Gerar flashcards com IA.
final gerarFlashcardsControllerProvider =
    NotifierProvider.autoDispose<GerarFlashcardsController, AsyncValue<void>>(
      GerarFlashcardsController.new,
    );

class GerarFlashcardsController extends AcaoController {
  /// Devolve quantos cards foram criados, ou `null` se deu erro
  /// (o erro fica no estado do provider).
  Future<int?> gerar({
    required AssuntoRef assunto,
    required int quantidade,
    Dificuldade dificuldade = Dificuldade.padrao,
  }) async {
    var criados = 0;
    final concluiu = await executar(() async {
      try {
        final novos = await ref
            .read(flashcardsRepositoryProvider)
            .gerar(
              materiaId: assunto.materiaId,
              assuntoId: assunto.assuntoId,
              quantidade: quantidade,
              dificuldade: dificuldade,
            );
        criados = novos.length;
      } finally {
        // Também no erro: se o app desistiu por tempo esgotado, o back-end
        // pode ter terminado e salvo os cards mesmo assim.
        if (ref.mounted) ref.invalidate(listaFlashcardsProvider(assunto));
      }
    });
    return concluiu ? criados : null;
  }
}

/// Estado de uma sessão de revisão: a fila (fixa durante a sessão) e o
/// progresso do aluno nela.
class EstadoRevisao {
  const EstadoRevisao({
    required this.cartoes,
    this.indice = 0,
    this.virado = false,
    this.enviando = false,
    this.lembrados = 0,
    this.erroEnvio,
  });

  final List<CartaoRevisao> cartoes;

  /// Posição do card atual; igual a `cartoes.length` quando terminou.
  final int indice;
  final bool virado;
  final bool enviando;
  final int lembrados;

  /// Erro ao enviar a avaliação do card atual (o card continua na tela).
  final Object? erroEnvio;

  bool get terminou => indice >= cartoes.length;
  CartaoRevisao? get atual => terminou ? null : cartoes[indice];
  int get revisados => indice;

  EstadoRevisao copiarCom({
    int? indice,
    bool? virado,
    bool? enviando,
    int? lembrados,
    Object? erroEnvio,
  }) {
    return EstadoRevisao(
      cartoes: cartoes,
      indice: indice ?? this.indice,
      virado: virado ?? this.virado,
      enviando: enviando ?? this.enviando,
      lembrados: lembrados ?? this.lembrados,
      // Sempre substituído: cada ação nova limpa o erro anterior.
      erroEnvio: erroEnvio,
    );
  }
}

/// Sessão de revisão. O argumento é o assunto para filtrar a fila
/// (`null` = fila completa, de todos os assuntos).
final sessaoRevisaoProvider = AsyncNotifierProvider.autoDispose
    .family<SessaoRevisaoController, EstadoRevisao, int?>(
      SessaoRevisaoController.new,
      retry: _semRetry,
    );

class SessaoRevisaoController extends AsyncNotifier<EstadoRevisao> {
  SessaoRevisaoController(this.idAssunto);

  final int? idAssunto;

  /// Mede o tempo de **lembrar** de cada card: da pergunta na tela até
  /// "Mostrar resposta" (enviado como `tempo_resposta_segundos`). O tempo
  /// lendo a resposta e escolhendo a nota não entra.
  /// Criado uma vez (`late`: só na primeira leitura, quando o `ref` já
  /// existe) e zerado a cada carga da fila, para não perder uma pausa.
  late final _cronometro = CronometroPausavel(
    relogio: ref.read(relogioProvider),
  );

  @override
  Future<EstadoRevisao> build() async {
    // A fila é carregada uma vez: um card avaliado sai da sessão mesmo que
    // tenha sido esquecido (o back-end o agenda para amanhã).
    final fila = await ref.watch(flashcardsRepositoryProvider).filaRevisao();
    // A rota não filtra por assunto; o filtro é feito aqui.
    final cartoes = idAssunto == null
        ? fila
        : fila.where((cartao) => cartao.idAssunto == idAssunto).toList();
    _cronometro.zerar();
    if (cartoes.isNotEmpty) _cronometro.focar(cartoes.first.id);
    return EstadoRevisao(cartoes: cartoes);
  }

  void virar() {
    final atual = state.value;
    final cartao = atual?.atual;
    if (atual == null || cartao == null || atual.virado) return;
    _cronometro.marcar(cartao.id);
    state = AsyncData(atual.copiarCom(virado: true));
  }

  /// App em segundo plano ou aba oculta: não conta como tempo de lembrar.
  void pausar() => _cronometro.pausar();

  void retomar() => _cronometro.retomar();

  Future<void> avaliar(QualidadeRevisao qualidade) async {
    final atual = state.value;
    final cartao = atual?.atual;
    if (atual == null || cartao == null || !atual.virado || atual.enviando) {
      return;
    }

    state = AsyncData(atual.copiarCom(enviando: true));
    try {
      await ref
          .read(flashcardsRepositoryProvider)
          .revisar(
            id: cartao.id,
            qualidade: qualidade,
            tempoRespostaSegundos: _cronometro.segundosAteMarca(cartao.id),
          );
    } on Object catch (erro) {
      if (ref.mounted) {
        state = AsyncData(atual.copiarCom(enviando: false, erroEnvio: erro));
      }
      return;
    }
    if (!ref.mounted) return;
    ref.invalidate(dashboardProvider);

    state = AsyncData(
      atual.copiarCom(
        indice: atual.indice + 1,
        virado: false,
        enviando: false,
        lembrados: atual.lembrados + (qualidade.lembrou ? 1 : 0),
      ),
    );
    final proximo = state.value?.atual;
    if (proximo != null) _cronometro.focar(proximo.id);
  }
}
