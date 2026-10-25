import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_providers.dart';
import 'package:study_mind/core/theme/app_tema.dart';
import 'package:study_mind/features/chat/presentation/screens/chat_screen.dart';
import 'package:study_mind/features/chat/presentation/widgets/chips_sugestao.dart';

import '../../helpers/fakes.dart';

/// Sobe a aba Chat com um servidor falso em que o aluno ainda não tem
/// nenhuma conversa (`GET /chat/conversas` → `[]`).
Widget _app(AdaptadorFalso servidor) {
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = servidor;
  return ProviderScope(
    overrides: [apiClientProvider.overrideWithValue(ApiClient(dio))],
    child: MaterialApp(theme: AppTema.claro, home: const ChatScreen()),
  );
}

AdaptadorFalso _semConversas() => AdaptadorFalso(
  (opcoes) async => opcoes.path == '/chat/conversas'
      ? const RespostaFalsa(200, [])
      : const RespostaFalsa(200, {}),
);

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('conversa vazia mostra o estado vazio e os chips de sugestão', (
    tester,
  ) async {
    // Celular (390×844), com o tema real do app.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_semConversas()));
    await tester.pumpAndSettle();

    expect(find.text('Tire dúvidas com a IA'), findsOneWidget);
    expect(find.byType(ChipsSugestao), findsOneWidget);
    for (final texto in ChipsSugestao.sugestoes) {
      expect(find.text(texto), findsOneWidget);
    }
  });
}
