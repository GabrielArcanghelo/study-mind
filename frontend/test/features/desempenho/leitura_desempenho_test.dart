import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:study_mind/features/desempenho/data/models/desempenho.dart';
import 'package:study_mind/features/desempenho/presentation/leitura_desempenho.dart';

import 'exemplo_desempenho.dart';

Desempenho _desempenho({
  Map<String, double?> faixas = const {},
  List<(double?, num?)> semanas = const [],
  int total = 30,
}) => Desempenho.fromJson(
  desempenhoJson(taxasPorFaixa: faixas, semanas: semanas, total: total),
);

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('fraseDeLeitura', () {
    test('sem respostas', () {
      expect(
        fraseDeLeitura(_desempenho(total: 0)),
        'Ainda não há respostas com tempo neste período.',
      );
    });

    test('menos de duas faixas com dados', () {
      expect(
        fraseDeLeitura(_desempenho(faixas: {'ate_10': 80})),
        'Ainda há poucas respostas para comparar as faixas de tempo.',
      );
    });

    test('diferença relevante entre as faixas', () {
      expect(
        fraseDeLeitura(
          _desempenho(faixas: {'ate_10': 50, '10_a_30': 85, 'mais_de_60': 62.5}),
        ),
        'Você acerta mais quando responde em 10 a 30 s (85%) do que em '
        'até 10 s (50%).',
      );
    });

    test('diferença pequena é "parecido"', () {
      expect(
        fraseDeLeitura(_desempenho(faixas: {'ate_10': 70, '30_a_60': 79.9})),
        'Seu acerto é parecido em todas as faixas de tempo.',
      );
    });

    test('acrescenta a subida entre a primeira e a última semana com dados', () {
      expect(
        fraseDeLeitura(
          _desempenho(
            faixas: {'ate_10': 70, '30_a_60': 75},
            semanas: [(null, null), (60, 10), (null, null), (72.5, 12)],
          ),
        ),
        'Seu acerto é parecido em todas as faixas de tempo. '
        'Ao longo das semanas, seu acerto subiu de 60% para 72,5%.',
      );
    });

    test('queda e estabilidade entre as semanas', () {
      final faixas = {'ate_10': 70.0, '30_a_60': 75.0};
      expect(
        fraseDeLeitura(_desempenho(faixas: faixas, semanas: [(80, 5), (60, 5)])),
        endsWith('seu acerto caiu de 80% para 60%.'),
      );
      expect(
        fraseDeLeitura(_desempenho(faixas: faixas, semanas: [(80, 5), (77, 5)])),
        endsWith('Seu acerto ficou estável ao longo das semanas.'),
      );
    });
  });

  test('formatarSegundos', () {
    expect(formatarSegundos(8), '8 s');
    expect(formatarSegundos(9.5), '9,5 s');
    expect(formatarSegundos(60), '1 min');
    expect(formatarSegundos(65), '1 min 5 s');
  });

  test('resumos para leitores de tela', () {
    final desempenho = _desempenho(
      faixas: {'ate_10': 80},
      semanas: [(75, 9.5)],
    );
    expect(
      resumoDasFaixas(desempenho),
      'Taxa de acerto por tempo de resposta. Até 10 s: 80%, 10 respostas; '
      '10 a 30 s: poucos dados, 2 respostas; 30 a 60 s: poucos dados, '
      '2 respostas; Mais de 60 s: poucos dados, 2 respostas.',
    );
    expect(
      resumoDoAcertoSemanal(desempenho),
      startsWith(
        'Taxa de acerto por semana. Semana de 05/10: 75%; '
        'Semana de 12/10: poucos dados;',
      ),
    );
    expect(
      resumoDoTempoSemanal(desempenho),
      startsWith('Tempo típico de resposta por semana. Semana de 05/10: 9,5 s;'),
    );
  });
}
