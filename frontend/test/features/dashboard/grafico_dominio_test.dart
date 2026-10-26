import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:study_mind/features/dashboard/presentation/widgets/grafico_dominio.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('desenha uma barra por item, com rótulos e resumo acessível', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: GraficoDominio(
              barras: [
                (rotulo: 'Química', valor: 30, cor: Colors.red),
                (rotulo: 'Matemática', valor: 72.5, cor: Colors.blue),
              ],
            ),
          ),
        ),
      ),
    );

    // Sem exceções de layout (overflow, rótulo fora do lugar etc.).
    expect(tester.takeException(), isNull);
    expect(
      find.bySemanticsLabel(RegExp('Química: 30%; Matemática: 72,5%')),
      findsOneWidget,
    );
    // Altura proporcional: 2 barras × 44 + 32 do eixo.
    expect(tester.getSize(find.byType(GraficoDominio)).height, 2 * 44 + 32);
    semantica.dispose();
  });
}
