import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/theme/app_tema.dart';
import 'package:study_mind/core/theme/dificuldade.dart';
import 'package:study_mind/core/utils/banca.dart';
import 'package:study_mind/shared/widgets/dialogo_quantidade.dart';

/// Tela mínima com um botão que abre a folha e guarda a escolha.
class _Tela extends StatefulWidget {
  const _Tela({this.comBanca = false});

  final bool comBanca;

  @override
  State<_Tela> createState() => _TelaState();
}

class _TelaState extends State<_Tela> {
  ConfigGeracao? config;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          TextButton(
            onPressed: () async {
              final escolha = await pedirGeracao(
                context,
                titulo: 'Gerar flashcards com IA',
                rotulo: 'Quantos flashcards?',
                maximo: 30,
                comEstiloDeBanca: widget.comBanca,
              );
              setState(() => config = escolha);
            },
            child: const Text('Abrir'),
          ),
          Text(
            config == null
                ? 'sem escolha'
                : '${config!.quantidade} ${config!.dificuldade.valorApi}'
                      '${widget.comBanca ? ' ${_estilo(config!.estilo)}' : ''}',
          ),
        ],
      ),
    );
  }
}

String _estilo(EstiloBanca estilo) =>
    '${estilo.banca ?? 'generico'} ${estilo.formato?.valorApi ?? '-'}';

void main() {
  Future<void> abrir(WidgetTester tester, {bool comBanca = false}) async {
    // Tela alta: a folha com o estilo de banca não precisa rolar no teste.
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(theme: AppTema.claro, home: _Tela(comBanca: comBanca)),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('mostra os três níveis e usa médio por padrão', (tester) async {
    await abrir(tester);

    expect(find.text('Nível de dificuldade'), findsOneWidget);
    expect(find.text('Fácil'), findsOneWidget);
    expect(find.text('Médio'), findsOneWidget);
    expect(find.text('Difícil'), findsOneWidget);

    await tester.tap(find.text('Gerar'));
    await tester.pumpAndSettle();

    expect(find.text('10 medio'), findsOneWidget);
  });

  testWidgets('devolve o nível escolhido junto da quantidade', (tester) async {
    await abrir(tester);

    await tester.tap(find.text('Difícil'));
    await tester.pumpAndSettle();
    expect(find.text(Dificuldade.dificil.descricao), findsOneWidget);

    await tester.tap(find.text('20'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gerar'));
    await tester.pumpAndSettle();

    expect(find.text('20 dificil'), findsOneWidget);
  });

  testWidgets('cancelar não devolve escolha', (tester) async {
    await abrir(tester);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(find.text('sem escolha'), findsOneWidget);
  });

  group('estilo de banca (questionários)', () {
    Future<void> escolherBanca(WidgetTester tester, String rotulo) async {
      await tester.tap(find.byType(DropdownButtonFormField<OpcaoBanca>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(rotulo).last);
      await tester.pumpAndSettle();
    }

    Future<void> gerar(WidgetTester tester) async {
      await tester.tap(find.text('Gerar'));
      await tester.pumpAndSettle();
    }

    testWidgets('não aparece nos flashcards', (tester) async {
      await abrir(tester);
      expect(find.text('Estilo de banca (opcional)'), findsNothing);
    });

    testWidgets('padrão é o genérico', (tester) async {
      await abrir(tester, comBanca: true);
      expect(find.text('Estilo de banca (opcional)'), findsOneWidget);
      expect(
        find.text('Questões genéricas, com 4 alternativas (A–D).'),
        findsOneWidget,
      );
      await gerar(tester);
      expect(find.text('10 medio generico -'), findsOneWidget);
    });

    testWidgets('banca da lista mostra o formato e envia só o nome', (
      tester,
    ) async {
      await abrir(tester, comBanca: true);
      await escolherBanca(tester, 'Cebraspe');
      expect(
        find.text('Questões no estilo Cebraspe, com itens Certo/Errado.'),
        findsOneWidget,
      );
      await gerar(tester);
      expect(find.text('10 medio Cebraspe -'), findsOneWidget);
    });

    testWidgets('"Outra" em branco continua genérico', (tester) async {
      await abrir(tester, comBanca: true);
      await escolherBanca(tester, 'Outra');
      expect(find.textContaining('sem ano ou edição'), findsOneWidget);
      expect(find.text('Formato das alternativas'), findsNothing);
      await gerar(tester);
      expect(find.text('10 medio generico -'), findsOneWidget);
    });

    testWidgets('"Outra" com ano não fecha a folha', (tester) async {
      await abrir(tester, comBanca: true);
      await escolherBanca(tester, 'Outra');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome da banca'),
        'FGV 2019',
      );
      await gerar(tester);
      expect(
        find.text('Informe só o nome da banca, sem ano ou edição.'),
        findsOneWidget,
      );
      expect(find.text('sem escolha'), findsOneWidget);
    });

    testWidgets('"Outra" com nome envia o formato escolhido', (tester) async {
      await abrir(tester, comBanca: true);
      await escolherBanca(tester, 'Outra');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome da banca'),
        'IBFC',
      );
      await tester.pumpAndSettle();
      expect(find.text('Formato das alternativas'), findsOneWidget);
      await tester.tap(find.text('A–D'));
      await tester.pumpAndSettle();
      await gerar(tester);
      expect(find.text('10 medio IBFC quatro'), findsOneWidget);
    });
  });
}
