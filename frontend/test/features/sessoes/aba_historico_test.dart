import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:study_mind/features/sessoes/data/models/filtro_historico.dart';
import 'package:study_mind/features/sessoes/presentation/widgets/aba_historico.dart';
import 'package:study_mind/features/sessoes/providers/sessoes_provider.dart';

import '../../helpers/fakes.dart';
import 'helpers_sessoes.dart';
import 'json_sessao.dart';

Map<String, dynamic> _pagina(
  List<Map<String, dynamic>> itens, {
  int? total,
  int tempo = 5400,
  int offset = 0,
}) =>
    {
      'itens': itens,
      'total': total ?? itens.length,
      'tempo_total_segundos': tempo,
      'limite': 20,
      'offset': offset,
    };

Map<String, dynamic> _concluida(int id) => {
      ...jsonSessao(
        status: 'concluida',
        concluidaEm: '2026-10-13T18:00:00Z',
      ),
      'id': id,
      'titulo': 'Sessão $id',
    };

/// Aba Histórico dentro de um GoRouter que lê o filtro da URL, como no app.
/// Devolve as URLs pedidas ao servidor falso.
Future<AdaptadorFalso> _montar(
  WidgetTester tester,
  RespostaFalsa Function(Uri uri) responder, {
  String inicial = '/agenda?aba=historico',
}) async {
  final adaptador = AdaptadorFalso((opcoes) async => responder(opcoes.uri));
  final router = GoRouter(
    initialLocation: inicial,
    routes: [
      GoRoute(
        path: '/agenda',
        builder: (_, estado) => Scaffold(
          body: AbaHistorico(
            filtro: FiltroHistorico.daQuery(estado.uri.queryParameters),
          ),
        ),
      ),
    ],
  );

  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessoesRepositoryProvider.overrideWithValue(repositorioFalso(adaptador)),
        catalogoAssuntosProvider.overrideWith((ref) async => catalogoDeTeste),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return adaptador;
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('mostra resumo do filtro inteiro e as sessões', (tester) async {
    final adaptador = await _montar(
      tester,
      (_) => RespostaFalsa(
        200,
        _pagina([_concluida(1), _concluida(2)], total: 7, tempo: 5400),
      ),
    );

    expect(find.text('7'), findsOneWidget);
    expect(find.text('sessões'), findsOneWidget);
    expect(find.text('1 h 30 min'), findsOneWidget);
    expect(find.text('Sessão 1'), findsOneWidget);
    expect(find.text('Sessão 2'), findsOneWidget);
    // Sem filtros na URL: últimos 30 dias e a primeira página.
    final consulta = adaptador.requisicoes.single.queryParameters;
    expect(consulta['offset'], 0);
    expect(consulta.containsKey('id_materia'), isFalse);
    expect(consulta.containsKey('status'), isFalse);
  });

  testWidgets('filtros da URL viram parâmetros da rota', (tester) async {
    final adaptador = await _montar(
      tester,
      (_) => RespostaFalsa(200, _pagina([_concluida(1)])),
      inicial: '/agenda?aba=historico&materia=1&status=concluida&periodo=7d',
    );

    final consulta = adaptador.requisicoes.single.queryParameters;
    expect(consulta['id_materia'], 1);
    expect(consulta['status'], 'concluida');
    expect(consulta['de'], endsWith('Z'));
    expect(consulta['ate'], endsWith('Z'));
  });

  testWidgets('vazio com filtros: mensagem e "Limpar filtros" refaz a busca',
      (tester) async {
    final adaptador = await _montar(
      tester,
      (_) => RespostaFalsa(200, _pagina([], tempo: 0)),
      inicial: '/agenda?aba=historico&status=perdida',
    );

    expect(
      find.text('Nenhuma sessão encontrada com esses filtros'),
      findsOneWidget,
    );

    await tester.tap(find.text('Limpar filtros'));
    await tester.pumpAndSettle();

    expect(adaptador.requisicoes.length, 2);
    expect(adaptador.requisicoes.last.queryParameters.containsKey('status'),
        isFalse);
    // Já no padrão, a mensagem muda e não há o que limpar.
    expect(find.text('Limpar filtros'), findsNothing);
    expect(find.text('Nenhuma sessão nos últimos 30 dias'), findsOneWidget);
  });

  testWidgets('carregar mais anexa a próxima página', (tester) async {
    final adaptador = await _montar(tester, (uri) {
      final offset = int.parse(uri.queryParameters['offset']!);
      return offset == 0
          ? RespostaFalsa(200, _pagina([_concluida(1)], total: 2))
          : RespostaFalsa(200, _pagina([_concluida(2)], total: 2, offset: 1));
    });

    expect(find.text('Sessão 2'), findsNothing);
    await tester.tap(find.text('Carregar mais'));
    await tester.pumpAndSettle();

    expect(find.text('Sessão 1'), findsOneWidget);
    expect(find.text('Sessão 2'), findsOneWidget);
    expect(adaptador.requisicoes.last.queryParameters['offset'], 1);
    expect(find.text('Carregar mais'), findsNothing);
  });

  testWidgets('erro mostra mensagem e permite tentar novamente',
      (tester) async {
    var chamadas = 0;
    await _montar(tester, (_) {
      chamadas++;
      return chamadas == 1
          ? const RespostaFalsa(500, {'erro': 'Falha no servidor.'})
          : RespostaFalsa(200, _pagina([_concluida(1)]));
    });

    expect(find.text('Falha no servidor.'), findsOneWidget);

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.text('Sessão 1'), findsOneWidget);
  });
}
