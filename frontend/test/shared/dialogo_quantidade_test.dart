import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/theme/app_tema.dart';
import 'package:study_mind/core/theme/dificuldade.dart';
import 'package:study_mind/shared/widgets/dialogo_quantidade.dart';

/// Tela mínima com um botão que abre a folha e guarda a escolha.
class _Tela extends StatefulWidget {
  const _Tela();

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
              );
              setState(() => config = escolha);
            },
            child: const Text('Abrir'),
          ),
          Text(
            config == null
                ? 'sem escolha'
                : '${config!.quantidade} ${config!.dificuldade.valorApi}',
          ),
        ],
      ),
    );
  }
}

void main() {
  Future<void> abrir(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTema.claro, home: const _Tela()),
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
}
