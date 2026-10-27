import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/features/flashcards/data/flashcards_repository.dart';
import 'package:study_mind/features/flashcards/data/models/qualidade_revisao.dart';
import 'package:study_mind/features/flashcards/providers/flashcards_provider.dart';
import 'package:study_mind/shared/providers/relogio_provider.dart';

import '../../helpers/fakes.dart';

const _fila = [
  {'id': 1, 'pergunta': 'P1', 'resposta': 'R1', 'id_assunto': 5},
  {'id': 2, 'pergunta': 'P2', 'resposta': 'R2', 'id_assunto': 8},
  {'id': 3, 'pergunta': 'P3', 'resposta': 'R3', 'id_assunto': 5},
];

const _resultado = {
  'id': 1,
  'repeticoes': 1,
  'intervalo_dias': 1,
  'fator_facilidade': 2.5,
  'proxima_revisao': '2026-10-14',
};

/// Monta o provider da sessão com um "servidor" falso. Devolve o container
/// e o adaptador (para conferir as requisições).
({ProviderContainer container, AdaptadorFalso adaptador}) _montar({
  int revisarStatus = 200,
  DateTime Function()? relogio,
}) {
  final adaptador = AdaptadorFalso((opcoes) async {
    if (opcoes.path == '/flashcards/revisao') {
      return const RespostaFalsa(200, _fila);
    }
    return revisarStatus == 200
        ? const RespostaFalsa(200, _resultado)
        : RespostaFalsa(revisarStatus, const {
            'erro': 'Flashcard não encontrado.',
          });
  });
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  final container = ProviderContainer.test(
    overrides: [
      flashcardsRepositoryProvider.overrideWithValue(
        FlashcardsRepository(ApiClient(dio)),
      ),
      if (relogio != null) relogioProvider.overrideWithValue(relogio),
    ],
  );
  return (container: container, adaptador: adaptador);
}

Future<EstadoRevisao> _iniciar(ProviderContainer container, int? idAssunto) {
  // Mantém o provider autoDispose vivo durante o teste.
  container.listen(sessaoRevisaoProvider(idAssunto), (_, _) {});
  return container.read(sessaoRevisaoProvider(idAssunto).future);
}

void main() {
  test('sem assunto, a sessão usa a fila inteira', () async {
    final (:container, adaptador: _) = _montar();
    final estado = await _iniciar(container, null);
    expect(estado.cartoes.map((c) => c.id), [1, 2, 3]);
  });

  test('com assunto, filtra a fila pelo id_assunto no app', () async {
    final (:container, :adaptador) = _montar();
    final estado = await _iniciar(container, 5);

    expect(estado.cartoes.map((c) => c.id), [1, 3]);
    // A rota do back-end continua sem filtro.
    expect(adaptador.requisicoes.single.uri.query, isEmpty);
  });

  test(
    'avaliar só funciona depois de virar e avança contando acertos',
    () async {
      final (:container, :adaptador) = _montar();
      await _iniciar(container, 5);
      final controller = container.read(sessaoRevisaoProvider(5).notifier);
      EstadoRevisao estado() => container.read(sessaoRevisaoProvider(5)).value!;

      // Sem virar, nada é enviado.
      await controller.avaliar(QualidadeRevisao.bom);
      expect(adaptador.chamadasPara('/flashcards/1/revisar'), 0);

      controller.virar();
      await controller.avaliar(QualidadeRevisao.bom);
      expect(estado().indice, 1);
      expect(estado().virado, isFalse);
      expect(estado().lembrados, 1);

      controller.virar();
      await controller.avaliar(QualidadeRevisao.naoLembrei);
      expect(estado().terminou, isTrue);
      expect(estado().revisados, 2);
      expect(estado().lembrados, 1);

      expect(adaptador.chamadasPara('/flashcards/1/revisar'), 1);
      expect(adaptador.chamadasPara('/flashcards/3/revisar'), 1);
    },
  );

  test('envia o tempo de lembrar: até virar, sem o tempo da nota', () async {
    var agora = DateTime.utc(2026, 10, 28, 12);
    void passar(int segundos) => agora = agora.add(Duration(seconds: segundos));
    final (:container, :adaptador) = _montar(relogio: () => agora);
    await _iniciar(container, 5);
    final controller = container.read(sessaoRevisaoProvider(5).notifier);

    passar(8);
    controller.virar(); // "Mostrar resposta"
    passar(30); // lendo a resposta e escolhendo a nota: não entra
    await controller.avaliar(QualidadeRevisao.bom);

    passar(4);
    controller.pausar(); // app em segundo plano
    passar(120);
    controller.retomar();
    passar(2);
    controller.virar();
    await controller.avaliar(QualidadeRevisao.bom);

    final tempos = adaptador.requisicoes
        .where((r) => r.path.endsWith('/revisar'))
        .map((r) => (r.data as Map)['tempo_resposta_segundos']);
    expect(tempos, [8, 6]);
  });

  test('erro ao avaliar mantém o card e guarda o erro', () async {
    final (:container, adaptador: _) = _montar(revisarStatus: 404);
    await _iniciar(container, null);
    final controller = container.read(sessaoRevisaoProvider(null).notifier);

    controller.virar();
    await controller.avaliar(QualidadeRevisao.facil);

    final estado = container.read(sessaoRevisaoProvider(null)).value!;
    expect(estado.indice, 0);
    expect(estado.virado, isTrue);
    expect(estado.enviando, isFalse);
    expect(estado.erroEnvio, isNotNull);
  });
}
