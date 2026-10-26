import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:study_mind/features/sessoes/data/models/contexto_estudar_agora.dart';
import 'package:study_mind/features/sessoes/data/models/sessao.dart';
import 'package:study_mind/features/sessoes/presentation/widgets/botao_estudar_agora.dart';
import 'package:study_mind/features/sessoes/providers/sessoes_provider.dart';

import 'helpers_sessoes.dart';
import 'json_sessao.dart';

/// O topo do Início (`BotaoEstudarAgora`) com o contexto vindo do servidor.
Future<void> _mostrarInicio(WidgetTester tester, Sessao? emAndamento) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        contextoEstudarAgoraProvider.overrideWith(
          (ref) async => ContextoEstudarAgora(
            idAssuntoSugerido: 7,
            sessaoEmAndamento: emAndamento,
          ),
        ),
        catalogoAssuntosProvider.overrideWith((ref) async => catalogoDeTeste),
      ],
      child: const MaterialApp(home: Scaffold(body: BotaoEstudarAgora())),
    ),
  );
}

/// Espera o contexto e o catálogo (servidor simulado).
Future<void> _esperar(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Sessao _imediata(Duration iniciadaHa) =>
    Sessao.fromJson(jsonImediata(iniciadaHa: iniciadaHa));

const _aviso = 'Conclua ou descarte.';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('imediata esquecida há dias: cartão avisa no Início', (
    tester,
  ) async {
    await _mostrarInicio(
      tester,
      _imediata(const Duration(days: 2, minutes: 1)),
    );
    await _esperar(tester);

    expect(find.text('Em andamento'), findsOneWidget);
    expect(
      find.text('Sessão aberta há 2 dias. Conclua ou descarte.'),
      findsOneWidget,
    );
    // O cronômetro para no teto, mesmo com a sessão aberta há 2 dias.
    expect(find.text('4:00:00'), findsOneWidget);
    expect(find.text('Estudar agora'), findsNothing);
  });

  testWidgets('imediata que acabou de passar do teto mostra as horas', (
    tester,
  ) async {
    await _mostrarInicio(
      tester,
      _imediata(const Duration(hours: 5, minutes: 10)),
    );
    await _esperar(tester);

    expect(
      find.text('Sessão aberta há 5 h. Conclua ou descarte.'),
      findsOneWidget,
    );
  });

  testWidgets('imediata dentro do teto: cronômetro progressivo, sem aviso', (
    tester,
  ) async {
    await _mostrarInicio(tester, _imediata(const Duration(hours: 1)));
    await _esperar(tester);

    expect(find.text('Em andamento'), findsOneWidget);
    expect(find.textContaining(_aviso), findsNothing);
    expect(find.textContaining('1:00:0'), findsOneWidget);
  });

  testWidgets('agendada com tempo esgotado não recebe o aviso', (tester) async {
    // Sessão de 1 h (13/10/2026), muito antes de "agora".
    await _mostrarInicio(tester, Sessao.fromJson(jsonSessao()));
    await _esperar(tester);

    expect(find.text('Fim!'), findsOneWidget);
    expect(find.textContaining(_aviso), findsNothing);
  });

  testWidgets('sem sessão em andamento mostra o botão', (tester) async {
    await _mostrarInicio(tester, null);
    await _esperar(tester);

    expect(find.text('Estudar agora'), findsOneWidget);
    expect(find.text('Em andamento'), findsNothing);
  });
}
