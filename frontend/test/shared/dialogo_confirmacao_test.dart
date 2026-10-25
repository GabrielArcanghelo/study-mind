import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/shared/widgets/dialogo_confirmacao.dart';

/// Tela mínima com um botão que abre o diálogo e guarda a resposta.
class _Tela extends StatefulWidget {
  const _Tela();

  @override
  State<_Tela> createState() => _TelaState();
}

class _TelaState extends State<_Tela> {
  bool? resposta;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          TextButton(
            onPressed: () async {
              final confirmou = await confirmarAcao(
                context,
                titulo: 'Excluir matéria?',
                mensagem: 'Esta ação não pode ser desfeita.',
                rotuloConfirmar: 'Excluir',
                destrutiva: true,
              );
              setState(() => resposta = confirmou);
            },
            child: const Text('Abrir'),
          ),
          Text('resposta: $resposta'),
        ],
      ),
    );
  }
}

void main() {
  Future<void> abrir(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: _Tela()));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('cancelar devolve false e não confirma', (tester) async {
    await abrir(tester);
    expect(find.text('Excluir matéria?'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(find.text('resposta: false'), findsOneWidget);
  });

  testWidgets('confirmar devolve true', (tester) async {
    await abrir(tester);

    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();

    expect(find.text('resposta: true'), findsOneWidget);
  });
}
