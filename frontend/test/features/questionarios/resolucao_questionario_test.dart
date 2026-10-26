import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/features/questionarios/data/models/questionario.dart';
import 'package:study_mind/features/questionarios/data/questionarios_repository.dart';
import 'package:study_mind/features/questionarios/providers/questionarios_provider.dart';

import '../../helpers/fakes.dart';

const _questionario = Questionario(
  id: 7,
  questoes: [
    Questao(id: 31, enunciado: 'Q1', alternativas: ['A', 'B']),
    Questao(id: 32, enunciado: 'Q2', alternativas: ['A', 'B']),
  ],
);

ProviderContainer _montar(AdaptadorFalso adaptador) {
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  final container = ProviderContainer.test(
    overrides: [
      questionariosRepositoryProvider.overrideWithValue(
        QuestionariosRepository(ApiClient(dio)),
      ),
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
