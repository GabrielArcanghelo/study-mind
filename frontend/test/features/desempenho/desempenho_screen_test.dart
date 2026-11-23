import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_providers.dart';
import 'package:study_mind/core/theme/app_tema.dart';
import 'package:study_mind/features/desempenho/data/models/filtro_desempenho.dart';
import 'package:study_mind/features/desempenho/presentation/screens/desempenho_screen.dart';
import 'package:study_mind/shared/widgets/carregando.dart';
import 'package:study_mind/shared/widgets/estado_vazio.dart';

import '../../helpers/fakes.dart';
import 'exemplo_desempenho.dart';

/// Sobe a tela com um servidor falso: `/materias` devolve uma lista vazia e
/// `/desempenho` devolve o que [desempenho] mandar.
Future<AdaptadorFalso> _mostrar(
  WidgetTester tester,
  Future<RespostaFalsa> Function() desempenho, {
  ThemeData? tema,
  Size tamanho = const Size(390, 844),
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final servidor = AdaptadorFalso(
    (opcoes) => opcoes.path == '/desempenho'
        ? desempenho()
        : Future.value(const RespostaFalsa(200, [])),
  );
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = servidor;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [apiClientProvider.overrideWithValue(ApiClient(dio))],
      child: MaterialApp(
        theme: tema ?? AppTema.claro,
        home: const DesempenhoScreen(
          filtro: FiltroDesempenho(semanas: 4, tipo: TipoResposta.questoes),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return servidor;
}

Finder _resumoAcessivel(String inicio) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      widget.excludeSemantics &&
      (widget.properties.label?.startsWith(inicio) ?? false),
);

final _comDados = desempenhoJson(
  taxasPorFaixa: {'ate_10': 50, '10_a_30': 85},
  semanas: [(null, null), (60, 10), (80, 14.5), (75, 12)],
  total: 40,
  excluidas: 6,
  taxaGeral: 70,
  medianaGeral: 12,
);

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  for (final (nome, tema) in [
    ('claro', AppTema.claro),
    ('escuro', AppTema.escuro),
  ]) {
    for (final (largura, tamanho) in [
      ('celular', const Size(390, 844)),
      ('navegador', const Size(1280, 900)),
    ]) {
      testWidgets('com dados: tema $nome, $largura', (tester) async {
        final servidor = await _mostrar(
          tester,
          () async => RespostaFalsa(200, _comDados),
          tema: tema,
          tamanho: tamanho,
        );

        expect(tester.takeException(), isNull); // sem overflow
        // Os filtros da URL vão para a API.
        final pedido = servidor.requisicoes.firstWhere(
          (r) => r.path == '/desempenho',
        );
        expect(pedido.queryParameters, {'semanas': '4', 'tipo': 'questoes'});

        expect(
          find.text(
            'Você acerta mais quando responde em 10 a 30 s (85%) do que em '
            'até 10 s (50%). Ao longo das semanas, seu acerto subiu de 60% '
            'para 75%.',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            '6 respostas antigas, sem tempo registrado, ficaram de fora.',
          ),
          findsOneWidget,
        );
        // Os gráficos ficam abaixo da dobra (o leitor de tela chega neles
        // rolando); aqui basta conferir o resumo que cada um anuncia.
        for (final inicio in [
          'Taxa de acerto por tempo de resposta. Até 10 s: 50%',
          'Taxa de acerto por semana. Semana de 05/10: poucos dados',
          'Tempo típico de resposta por semana. Semana de 05/10: poucos dados',
        ]) {
          expect(_resumoAcessivel(inicio), findsOneWidget);
        }
      });
    }
  }

  testWidgets('carregando', (tester) async {
    final nuncaResponde = Completer<RespostaFalsa>();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
      ..httpClientAdapter = AdaptadorFalso(
        (opcoes) => opcoes.path == '/desempenho'
            ? nuncaResponde.future
            : Future.value(const RespostaFalsa(200, [])),
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(ApiClient(dio))],
        child: MaterialApp(
          theme: AppTema.claro,
          home: const DesempenhoScreen(filtro: FiltroDesempenho()),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(Carregando), findsOneWidget);
    // Libera a requisição pendente para o teste terminar limpo.
    nuncaResponde.complete(RespostaFalsa(200, desempenhoJson()));
    await tester.pumpAndSettle();
  });

  testWidgets('erro mostra a mensagem do back-end e tentar de novo', (
    tester,
  ) async {
    var chamadas = 0;
    await _mostrar(tester, () async {
      chamadas++;
      return const RespostaFalsa(400, {
        'erro': 'O parâmetro semanas deve ser 4, 8 ou 12.',
      });
    });

    expect(
      find.text('O parâmetro semanas deve ser 4, 8 ou 12.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(chamadas, 2);
  });

  testWidgets('vazio mostra o estado vazio e as excluídas', (tester) async {
    await _mostrar(
      tester,
      () async => RespostaFalsa(200, desempenhoJson(excluidas: 1)),
    );

    expect(find.byType(EstadoVazio), findsOneWidget);
    expect(find.text('Sem respostas neste período'), findsOneWidget);
    expect(
      find.text('1 resposta antiga, sem tempo registrado, ficou de fora.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'responsividade no celular estreito (320 px): rótulos das faixas não se sobrepõem',
    (tester) async {
      await _mostrar(
        tester,
        () async => RespostaFalsa(200, _comDados),
        tamanho: const Size(320, 640),
      );

      expect(tester.takeException(), isNull);

      final rotulos = ['Até 10 s', '10 a 30 s', '30 a 60 s', 'Mais de 60 s'];
      final retangulos = [
        for (final texto in rotulos) tester.getRect(find.text(texto)),
      ];
      for (var i = 0; i < retangulos.length - 1; i++) {
        expect(
          retangulos[i].right,
          lessThanOrEqualTo(retangulos[i + 1].left),
          reason:
              'O rótulo "${rotulos[i]}" não pode invadir "${rotulos[i + 1]}"',
        );
      }
    },
  );
}
