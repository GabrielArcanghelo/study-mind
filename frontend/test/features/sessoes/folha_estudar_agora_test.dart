import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:study_mind/features/sessoes/data/models/contexto_estudar_agora.dart';
import 'package:study_mind/features/sessoes/data/models/sessao.dart';
import 'package:study_mind/features/sessoes/presentation/widgets/botao_estudar_agora.dart';
import 'package:study_mind/features/sessoes/providers/sessoes_provider.dart';

import '../../helpers/fakes.dart';
import 'helpers_sessoes.dart';
import 'json_sessao.dart';

/// Início (só o botão) → folha → timer, com o servidor falso.
Future<AdaptadorFalso> _montar(
  WidgetTester tester, {
  int? sugerido,
  CatalogoAssuntos catalogo = catalogoDeTeste,
  RespostaFalsa? resposta,
  ContextoEstudarAgora? contextoRecarregado,
}) async {
  var chamadasDoContexto = 0;
  final adaptador = AdaptadorFalso(
    (_) async => resposta ?? RespostaFalsa(201, jsonSessao(imediata: true)),
  );
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: BotaoEstudarAgora(),
          ),
        ),
      ),
      GoRoute(
        path: '/agenda/sessoes/:id',
        builder: (_, estado) => Text('Timer ${estado.pathParameters['id']}'),
      ),
      GoRoute(path: '/estudar', builder: (_, _) => const Text('Aba Estudar')),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessoesRepositoryProvider.overrideWithValue(
          repositorioFalso(adaptador),
        ),
        catalogoAssuntosProvider.overrideWith((ref) async => catalogo),
        // A primeira leitura abre a folha; as seguintes vêm depois de uma ação.
        contextoEstudarAgoraProvider.overrideWith((ref) async {
          chamadasDoContexto++;
          return chamadasDoContexto > 1 && contextoRecarregado != null
              ? contextoRecarregado
              : ContextoEstudarAgora(idAssuntoSugerido: sugerido);
        }),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pump();
  return adaptador;
}

Future<void> _clicar(WidgetTester tester, String texto) async {
  await tester.tap(find.text(texto));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('caso comum em 2 cliques: Estudar agora → Iniciar', (
    tester,
  ) async {
    final adaptador = await _montar(tester, sugerido: 9);

    await _clicar(tester, 'Estudar agora'); // 1
    expect(find.text('História › Brasil Colônia'), findsOneWidget);
    await _clicar(tester, 'Iniciar'); // 2

    final requisicao = adaptador.requisicoes.single;
    expect(
      (requisicao.method, requisicao.path),
      ('POST', '/sessoes/estudar-agora'),
    );
    expect(requisicao.data, {'id_assunto': 9});
    expect(find.text('Timer 12'), findsOneWidget);
  });

  testWidgets('outro assunto em 3 cliques', (tester) async {
    final adaptador = await _montar(tester, sugerido: 9);

    await _clicar(tester, 'Estudar agora'); // 1
    await _clicar(tester, 'Equações'); // 2
    expect(find.text('Matemática › Equações'), findsOneWidget);
    await _clicar(tester, 'Iniciar'); // 3

    expect(adaptador.requisicoes.single.data, {'id_assunto': 8});
    expect(find.text('Timer 12'), findsOneWidget);
  });

  testWidgets('primeiro uso: nada pré-selecionado e Iniciar desabilitado', (
    tester,
  ) async {
    final adaptador = await _montar(tester);

    await _clicar(tester, 'Estudar agora');

    expect(find.text('Nenhum assunto escolhido'), findsOneWidget);
    final iniciar = find.widgetWithText(FilledButton, 'Iniciar');
    expect(tester.widget<FilledButton>(iniciar).onPressed, isNull);
    // Matéria sem assunto aparece, mas não pode ser escolhida (RN03).
    expect(find.text('Física'), findsOneWidget);
    expect(
      find.text('Sem assuntos — cadastre um na aba Estudar'),
      findsOneWidget,
    );
    expect(adaptador.requisicoes, isEmpty);
  });

  testWidgets('sem nenhum assunto: estado vazio leva para Estudar', (
    tester,
  ) async {
    await _montar(
      tester,
      catalogo: const CatalogoAssuntos([
        (id: 3, nome: 'Física', cor: null, assuntos: []),
      ]),
    );

    await _clicar(tester, 'Estudar agora');
    expect(find.text('Nenhum assunto para estudar'), findsOneWidget);
    await _clicar(tester, 'Ir para Estudar');

    expect(find.text('Aba Estudar'), findsOneWidget);
  });

  testWidgets('409: mostra o erro e "Ver sessão em andamento"', (tester) async {
    await _montar(
      tester,
      sugerido: 7,
      resposta: const RespostaFalsa(409, {
        'erro': 'Já existe uma sessão em andamento.',
        'id_sessao_em_andamento': 3,
      }),
      // Recarregado depois do 409: já traz a sessão que existia (aberta em
      // outro aparelho, por exemplo).
      contextoRecarregado: ContextoEstudarAgora(
        idAssuntoSugerido: 7,
        sessaoEmAndamento: Sessao.fromJson({...jsonSessao(), 'id': 3}),
      ),
    );

    await _clicar(tester, 'Estudar agora');
    await _clicar(tester, 'Iniciar');

    expect(find.text('Já existe uma sessão em andamento.'), findsOneWidget);
    await _clicar(tester, 'Ver sessão em andamento');
    expect(find.text('Timer 3'), findsOneWidget);
  });
}
