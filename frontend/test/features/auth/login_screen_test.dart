import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_providers.dart';
import 'package:study_mind/features/auth/presentation/screens/login_screen.dart';

import '../../helpers/fakes.dart';

void main() {
  Future<void> abrirLogin(
    WidgetTester tester, {
    bool senhaRedefinida = false,
  }) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(TokenStorageFalso()),
        ],
        child: MaterialApp(
          home: LoginScreen(senhaRedefinida: senhaRedefinida),
        ),
      ),
    );
  }

  testWidgets('tem o link "Esqueci minha senha"', (tester) async {
    await abrirLogin(tester);

    expect(find.text('Esqueci minha senha'), findsOneWidget);
    expect(find.text('Senha redefinida! Entre com a nova senha.'), findsNothing);
  });

  testWidgets('depois de redefinir, mostra o aviso de sucesso', (tester) async {
    await abrirLogin(tester, senhaRedefinida: true);

    expect(
      find.text('Senha redefinida! Entre com a nova senha.'),
      findsOneWidget,
    );
  });

  testWidgets('mostra os erros de validação sem chamar a API', (tester) async {
    await abrirLogin(tester);

    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pump();

    expect(find.text('Informe o e-mail.'), findsOneWidget);
    expect(find.text('Informe a senha.'), findsOneWidget);
  });

  testWidgets('recusa e-mail em formato inválido', (tester) async {
    await abrirLogin(tester);

    await tester.enterText(find.byType(TextFormField).first, 'maria');
    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pump();

    expect(find.text('Informe um e-mail válido.'), findsOneWidget);
  });
}
