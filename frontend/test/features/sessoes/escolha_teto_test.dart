import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:study_mind/features/sessoes/presentation/screens/sessao_screen.dart';
import 'package:study_mind/features/sessoes/providers/sessoes_provider.dart';

import '../../helpers/fakes.dart';
import 'helpers_sessoes.dart';

/// Tela do timer de uma sessão imediata, com o servidor falso respondendo
/// `GET /sessoes/12` com [sessao] e registrando as ações.
Future<AdaptadorFalso> _abrirTimer(
  WidgetTester tester,
  Map<String, dynamic> sessao,
) async {
  final adaptador = AdaptadorFalso(
    (opcoes) async => RespostaFalsa(200, sessao),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessoesRepositoryProvider.overrideWithValue(
          repositorioFalso(adaptador),
        ),
        catalogoAssuntosProvider.overrideWith((ref) async => catalogoDeTeste),
      ],
      child: const MaterialApp(home: SessaoScreen(sessaoId: 12)),
    ),
  );
  await _esperarServidor(tester);
  return adaptador;
}

/// Dá tempo para as requisições ao servidor falso (e as respostas) correrem.
Future<void> _esperarServidor(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Botão preenchido (de qualquer variante: `.icon`, `.tonalIcon`...) com [texto].
Finder _botao(String texto) => find.ancestor(
  of: find.text(texto),
  matching: find.byWidgetPredicate((widget) => widget is FilledButton),
);

Future<void> _tocar(WidgetTester tester, String texto) async {
  await tester.ensureVisible(find.text(texto));
  await tester.pump();
  await tester.tap(find.text(texto));
}

List<String> _acoes(AdaptadorFalso adaptador) => [
  for (final r in adaptador.requisicoes)
    if (r.method == 'POST') r.path,
];

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('sessão imediata que passou do teto de 4 h', () {
    testWidgets('mostra as duas opções com o mesmo destaque e a explicação', (
      tester,
    ) async {
      await _abrirTimer(
        tester,
        jsonImediata(iniciadaHa: const Duration(days: 2, minutes: 1)),
      );

      final concluir = _botao('Concluir e registrar 4 h');
      final descartar = _botao('Descartar sessão');
      expect(concluir, findsOneWidget);
      expect(descartar, findsOneWidget);
      // Mesmo tipo de botão e mesmo tamanho: nenhuma das duas é "a principal".
      expect(
        tester.widget(concluir).runtimeType,
        tester.widget(descartar).runtimeType,
      );
      expect(tester.getSize(concluir), tester.getSize(descartar));

      expect(find.textContaining('aberta há 2 dias'), findsOneWidget);
      expect(
        find.textContaining('descarte: nada é registrado'),
        findsOneWidget,
      );
      // O botão normal de concluir dá lugar à escolha.
      expect(find.text('Concluir sessão'), findsNothing);
      expect(find.text('Limite atingido'), findsOneWidget);
      expect(find.text('4:00:00'), findsOneWidget);
    });

    testWidgets('"Concluir e registrar 4 h" conclui sem perguntar', (
      tester,
    ) async {
      final adaptador = await _abrirTimer(
        tester,
        jsonImediata(iniciadaHa: const Duration(hours: 5)),
      );

      await _tocar(tester, 'Concluir e registrar 4 h');
      await _esperarServidor(tester);

      expect(_acoes(adaptador), ['/sessoes/12/concluir']);
    });

    testWidgets('"Descartar sessão" confirma e cancela a sessão', (
      tester,
    ) async {
      final adaptador = await _abrirTimer(
        tester,
        jsonImediata(iniciadaHa: const Duration(hours: 5)),
      );

      await _tocar(tester, 'Descartar sessão');
      await tester.pumpAndSettle();
      expect(find.text('Descartar sessão?'), findsOneWidget);
      expect(_acoes(adaptador), isEmpty);

      await tester.tap(find.text('Descartar'));
      await _esperarServidor(tester);

      expect(_acoes(adaptador), ['/sessoes/12/cancelar']);
    });
  });

  testWidgets('perto do teto: aviso e botões normais', (tester) async {
    await _abrirTimer(
      tester,
      jsonImediata(iniciadaHa: const Duration(hours: 3, minutes: 45)),
    );

    expect(find.textContaining('para o limite de 4 h'), findsOneWidget);
    expect(find.text('Concluir sessão'), findsOneWidget);
    expect(find.text('Descartar sessão'), findsOneWidget);
    expect(find.text('Concluir e registrar 4 h'), findsNothing);
    expect(find.text('estudados'), findsOneWidget);
  });

  testWidgets('longe do teto: sem aviso', (tester) async {
    await _abrirTimer(
      tester,
      jsonImediata(iniciadaHa: const Duration(minutes: 20)),
    );

    expect(find.textContaining('para o limite de 4 h'), findsNothing);
    expect(find.text('Concluir sessão'), findsOneWidget);
  });
}
