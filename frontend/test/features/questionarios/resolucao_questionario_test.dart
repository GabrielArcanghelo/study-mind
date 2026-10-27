import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/features/questionarios/data/models/questionario.dart';
import 'package:study_mind/features/questionarios/data/questionarios_repository.dart';
import 'package:study_mind/features/questionarios/providers/questionarios_provider.dart';
import 'package:study_mind/shared/providers/relogio_provider.dart';

import '../../helpers/fakes.dart';

const _questionario = Questionario(
  id: 7,
  questoes: [
    Questao(id: 31, enunciado: 'Q1', alternativas: ['A', 'B']),
    Questao(id: 32, enunciado: 'Q2', alternativas: ['A', 'B']),
  ],
);

ProviderContainer _montar(
  AdaptadorFalso adaptador, {
  DateTime Function()? relogio,
}) {
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  final container = ProviderContainer.test(
    overrides: [
      questionariosRepositoryProvider.overrideWithValue(
        QuestionariosRepository(ApiClient(dio)),
      ),
      if (relogio != null) relogioProvider.overrideWithValue(relogio),
    ],
  );
  // Mantém o provider autoDispose vivo durante o teste.
  container.listen(resolucaoQuestionarioProvider(7), (_, _) {});
  return container;
}

void main() {
  test('escolher, enviar e refazer', () async {
    final adaptador = AdaptadorFalso(
      (_) async => const RespostaFalsa(200, {
        'id_tentativa': 1,
        'pontuacao': 50,
        'acertos': 1,
        'total_questoes': 2,
        'detalhes': [],
      }),
    );
    final container = _montar(adaptador);
    final controller = container.read(
      resolucaoQuestionarioProvider(7).notifier,
    );
    EstadoResolucao estado() =>
        container.read(resolucaoQuestionarioProvider(7));

    controller.escolher(31, 'A');
    controller.escolher(31, 'B'); // trocar de ideia substitui a escolha
    expect(estado().escolhas, {31: 'B'});

    await controller.enviar(_questionario);
    expect(estado().corrigido, isTrue);
    expect(estado().resultado!.pontuacao, 50.0);

    // Depois de corrigido, não muda mais as escolhas nem reenvia.
    controller.escolher(32, 'A');
    await controller.enviar(_questionario);
    expect(estado().escolhas, {31: 'B'});
    expect(adaptador.requisicoes, hasLength(1));

    controller.refazer();
    expect(estado().corrigido, isFalse);
    expect(estado().escolhas, isEmpty);
  });

  test('envia o tempo em foco até a última troca de alternativa', () async {
    var agora = DateTime.utc(2026, 10, 28, 12);
    void passar(int segundos) => agora = agora.add(Duration(seconds: segundos));
    final adaptador = AdaptadorFalso(
      (_) async => const RespostaFalsa(200, {
        'id_tentativa': 1,
        'pontuacao': 50,
        'acertos': 1,
        'total_questoes': 2,
        'detalhes': [],
      }),
    );
    final container = _montar(adaptador, relogio: () => agora);
    final controller = container.read(
      resolucaoQuestionarioProvider(7).notifier,
    );

    controller.focar(31);
    passar(12);
    controller.escolher(31, 'A');
    passar(5);
    controller.escolher(31, 'A'); // mesma alternativa: não é escolha nova
    controller.focar(32); // rolou até a questão 2 e não respondeu
    passar(40);
    controller.focar(31); // voltou e trocou de ideia
    passar(3);
    controller.escolher(31, 'B');
    passar(60); // releu sem trocar: não soma
    controller.focar(32);

    await controller.enviar(_questionario);

    final respostas =
        (adaptador.requisicoes.single.data as Map)['respostas'] as List;
    expect(respostas, [
      {
        'id_questao': 31,
        'alternativa_selecionada': 'B',
        'tempo_resposta_segundos': 20,
      },
      // Em branco: sem tempo (o back-end grava NULL).
      {'id_questao': 32, 'alternativa_selecionada': null},
    ]);
  });

  test('refazer zera os tempos', () async {
    var agora = DateTime.utc(2026, 10, 28, 12);
    final adaptador = AdaptadorFalso(
      (_) async => const RespostaFalsa(200, {
        'id_tentativa': 1,
        'pontuacao': 0,
        'acertos': 0,
        'total_questoes': 2,
        'detalhes': [],
      }),
    );
    final container = _montar(adaptador, relogio: () => agora);
    final controller = container.read(
      resolucaoQuestionarioProvider(7).notifier,
    );

    controller.focar(31);
    agora = agora.add(const Duration(seconds: 50));
    controller.escolher(31, 'A');
    await controller.enviar(_questionario);
    controller.refazer();

    controller.focar(31);
    agora = agora.add(const Duration(seconds: 4));
    controller.escolher(31, 'A');
    await controller.enviar(_questionario);

    final respostas =
        (adaptador.requisicoes.last.data as Map)['respostas'] as List;
    expect((respostas.first as Map)['tempo_resposta_segundos'], 4);
  });

  test('sem nenhuma escolha não envia', () async {
    final adaptador = AdaptadorFalso((_) async => const RespostaFalsa(200));
    final container = _montar(adaptador);

    await container
        .read(resolucaoQuestionarioProvider(7).notifier)
        .enviar(_questionario);

    expect(adaptador.requisicoes, isEmpty);
  });

  test('erro no envio mantém as escolhas e guarda o erro', () async {
    final adaptador = AdaptadorFalso(
      (_) async => const RespostaFalsa(400, {
        'erro': 'A questão 31 foi respondida mais de uma vez.',
      }),
    );
    final container = _montar(adaptador);
    final controller = container.read(
      resolucaoQuestionarioProvider(7).notifier,
    );

    controller.escolher(31, 'A');
    await controller.enviar(_questionario);

    final estado = container.read(resolucaoQuestionarioProvider(7));
    expect(estado.corrigido, isFalse);
    expect(estado.enviando, isFalse);
    expect(estado.escolhas, {31: 'A'});
    expect(estado.erroEnvio, isNotNull);
  });
}
