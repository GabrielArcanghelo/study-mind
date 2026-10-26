import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:study_mind/core/utils/datas.dart';
import 'package:study_mind/features/metas/data/models/metas.dart';
import 'package:study_mind/features/metas/presentation/widgets/cartao_metas.dart';

ProgressoMetas _metas({
  ProgressoMeta diaria = const ProgressoMeta(minutosEstudados: 0),
  ProgressoMeta semanal = const ProgressoMeta(minutosEstudados: 0),
}) => ProgressoMetas(
  diaria: diaria,
  semanal: semanal,
  inicioSemana: const DataCalendario(2026, 10, 12),
);

Future<void> _mostrar(WidgetTester tester, ProgressoMetas metas) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: CartaoMetas(metas: metas)),
      ),
    ),
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('mensagemDaMeta', () {
    test('abaixo da meta diz quanto falta', () {
      const meta = ProgressoMeta(
        metaMinutos: 60,
        minutosEstudados: 45,
        percentual: 75,
      );
      expect(
        mensagemDaMeta(meta, periodo: 'de hoje'),
        'Faltam 15 min para a meta de hoje.',
      );
    });

    test('faltando mais de uma hora usa horas', () {
      const meta = ProgressoMeta(
        metaMinutos: 300,
        minutosEstudados: 210,
        percentual: 70,
      );
      expect(
        mensagemDaMeta(meta, periodo: 'da semana'),
        'Faltam 1 h 30 min para a meta da semana.',
      );
    });

    test('ao atingir dá parabéns', () {
      const meta = ProgressoMeta(
        metaMinutos: 60,
        minutosEstudados: 60,
        percentual: 100,
      );
      expect(
        mensagemDaMeta(meta, periodo: 'de hoje'),
        'Meta de hoje cumprida! Parabéns! 🎉',
      );
    });
  });

  test('rotuloDaSemana mostra segunda a domingo', () {
    expect(rotuloDaSemana(_metas()), 'Esta semana (12/10 a 18/10)');
  });

  testWidgets('sem metas mostra o convite para definir', (tester) async {
    await _mostrar(tester, _metas());

    expect(find.text('Defina suas metas'), findsOneWidget);
    expect(find.text('Definir metas'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('acima de 100% mostra o valor real e a barra cheia', (
    tester,
  ) async {
    await _mostrar(
      tester,
      _metas(
        diaria: const ProgressoMeta(
          metaMinutos: 60,
          minutosEstudados: 72,
          percentual: 120,
        ),
        semanal: const ProgressoMeta(
          metaMinutos: 300,
          minutosEstudados: 72,
          percentual: 24,
        ),
      ),
    );

    expect(find.text('120%'), findsOneWidget);
    final barras = tester
        .widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        )
        .toList();
    expect(barras.first.value, 1.0);
    expect(barras.last.value, closeTo(0.24, 0.0001));
    expect(find.text('Meta de hoje cumprida! Parabéns! 🎉'), findsOneWidget);
    expect(
      find.text('Faltam 3 h 48 min para a meta da semana.'),
      findsOneWidget,
    );
    expect(find.text('Esta semana (12/10 a 18/10)'), findsOneWidget);
    expect(find.text('Editar'), findsOneWidget);
  });

  testWidgets('com uma meta só, a outra aparece como "Sem meta"', (
    tester,
  ) async {
    await _mostrar(
      tester,
      _metas(
        semanal: const ProgressoMeta(
          metaMinutos: 300,
          minutosEstudados: 30,
          percentual: 10,
        ),
      ),
    );

    expect(find.text('Sem meta diária'), findsOneWidget);
    expect(find.text('30 min de 5 h'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });
}
