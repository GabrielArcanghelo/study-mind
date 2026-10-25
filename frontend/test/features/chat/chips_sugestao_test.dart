import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/features/chat/presentation/widgets/chips_sugestao.dart';

Widget _app(Widget filho) => MaterialApp(home: Scaffold(body: filho));

void main() {
  testWidgets('com o campo vazio, mostra os chips e tocar envia o texto', (
    tester,
  ) async {
    final campo = TextEditingController();
    String? enviado;
    await tester.pumpWidget(
      _app(
        ChipsSugestao(
          controller: campo,
          habilitado: true,
          aoEscolher: (texto) => enviado = texto,
        ),
      ),
    );

    expect(find.text('Ajuste meu cronograma'), findsOneWidget);
    expect(find.text('Como estão minhas metas?'), findsOneWidget);

    await tester.tap(find.text('Ajuste meu cronograma'));
    expect(enviado, 'Ajuste meu cronograma');
  });

  testWidgets('somem quando o aluno digita, para não apagar o texto', (
    tester,
  ) async {
    final campo = TextEditingController();
    await tester.pumpWidget(
      _app(
        ChipsSugestao(controller: campo, habilitado: true, aoEscolher: (_) {}),
      ),
    );

    campo.text = 'Minha dúvida';
    await tester.pump();
    expect(find.text('Ajuste meu cronograma'), findsNothing);

    campo.clear();
    await tester.pump();
    expect(find.text('Ajuste meu cronograma'), findsOneWidget);
  });

  testWidgets(
    'com o envio bloqueado (limite diário ou IA respondendo), somem',
    (tester) async {
      await tester.pumpWidget(
        _app(
          ChipsSugestao(
            controller: TextEditingController(),
            habilitado: false,
            aoEscolher: (_) {},
          ),
        ),
      );

      expect(find.byType(OutlinedButton), findsNothing);
    },
  );
}
