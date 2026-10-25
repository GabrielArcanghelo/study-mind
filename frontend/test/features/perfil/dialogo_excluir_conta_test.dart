import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_providers.dart';
import 'package:study_mind/features/perfil/presentation/widgets/dialogo_excluir_conta.dart';

import '../../helpers/fakes.dart';

Future<AdaptadorFalso> _mostrar(
  WidgetTester tester, {
  RespostaFalsa resposta = const RespostaFalsa(403, {
    'erro': 'Senha incorreta.',
  }),
}) async {
  final adaptador = AdaptadorFalso((_) async => resposta);
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tokenStorageProvider.overrideWithValue(TokenStorageFalso()),
        apiClientProvider.overrideWithValue(ApiClient(dio)),
      ],
      child: const MaterialApp(home: Scaffold(body: DialogoExcluirConta())),
    ),
  );
  return adaptador;
}

FilledButton _botaoExcluir(WidgetTester tester) => tester.widget<FilledButton>(
  find.widgetWithText(FilledButton, 'Excluir conta'),
);

void main() {
  testWidgets('o botão só habilita com a senha E a caixa marcada', (
    tester,
  ) async {
    await _mostrar(tester);
    expect(_botaoExcluir(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextFormField), 'segredo123');
    await tester.pump();
    expect(_botaoExcluir(tester).onPressed, isNull, reason: 'falta a caixa');

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(_botaoExcluir(tester).onPressed, isNotNull);

    await tester.enterText(find.byType(TextFormField), '');
    await tester.pump();
    expect(_botaoExcluir(tester).onPressed, isNull, reason: 'falta a senha');
  });

  testWidgets('senha errada mostra o erro dentro do diálogo', (tester) async {
    final adaptador = await _mostrar(tester);

    await tester.enterText(find.byType(TextFormField), 'errada');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir conta'));
    await tester.pumpAndSettle();

    expect(adaptador.requisicoes.single.data, {'senha': 'errada'});
    expect(find.text('Senha incorreta.'), findsOneWidget);
  });
}
