import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_providers.dart';
import 'package:study_mind/features/auth/presentation/screens/redefinir_senha_screen.dart';

import '../../helpers/fakes.dart';

void main() {
  Future<void> abrirTela(WidgetTester tester) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(TokenStorageFalso()),
        ],
        child: const MaterialApp(
          home: RedefinirSenhaScreen(email: 'ana@teste.com'),
        ),
      ),
    );
  }

  testWidgets('mostra para qual e-mail o código foi enviado', (tester) async {
    await abrirTela(tester);

    expect(find.textContaining('ana@teste.com'), findsOneWidget);
  });

  testWidgets('valida código, senha e confirmação sem chamar a API', (
    tester,
  ) async {
    await abrirTela(tester);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), '123');
    await tester.enterText(campos.at(1), 'segredo1');
    await tester.enterText(campos.at(2), 'outra123');
    await tester.ensureVisible(find.text('Redefinir senha'));
    await tester.tap(find.text('Redefinir senha'));
    await tester.pump();

    expect(find.text('O código deve ter 6 dígitos.'), findsOneWidget);
    expect(find.text('As senhas não coincidem.'), findsOneWidget);
  });

  testWidgets('o campo do código aceita só dígitos, no máximo 6', (
    tester,
  ) async {
    await abrirTela(tester);

    await tester.enterText(find.byType(TextFormField).first, '12a34567');

    expect(find.text('123456'), findsOneWidget);
  });

  testWidgets('"Reenviar código" só libera depois de 60 segundos', (
    tester,
  ) async {
    await abrirTela(tester);

    expect(find.text('Reenviar código em 60 s'), findsOneWidget);

    await tester.pump(const Duration(seconds: 59));
    expect(find.text('Reenviar código em 1 s'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Reenviar código'), findsOneWidget);
  });
}
