import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_exception.dart';
import 'package:study_mind/core/theme/app_tema.dart';
import 'package:study_mind/shared/widgets/geracao_ia.dart';

const _avisoCota = 'Você atingiu o limite de 30 usos da IA por dia. Volte amanhã!';
const _avisoRajada =
    'Você está usando a IA rápido demais. Aguarde um minuto e tente novamente.';

/// Tela mínima: o botão roda [gerarComIa] com respostas pré-definidas.
class _Tela extends StatefulWidget {
  const _Tela({required this.respostas});

  /// Cada tentativa consome um item: um [ApiException] (falha) ou um texto.
  final List<Object> respostas;

  @override
  State<_Tela> createState() => _TelaState();
}

class _TelaState extends State<_Tela> {
  var _tentativa = 0;
  Object? _erro;
  String resultado = 'nada';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          TextButton(
            onPressed: () async {
              final valor = await gerarComIa<String>(
                context,
                gerar: () async {
                  final resposta = widget.respostas[_tentativa++];
                  if (resposta is String) return resposta;
                  _erro = resposta;
                  return null;
                },
                erroAtual: () => _erro,
              );
              setState(() => resultado = valor ?? 'desistiu');
            },
            child: const Text('Gerar'),
          ),
          Text(resultado),
        ],
      ),
    );
  }
}

Future<void> _gerar(WidgetTester tester, List<Object> respostas) async {
  await tester.pumpWidget(
    MaterialApp(theme: AppTema.claro, home: _Tela(respostas: respostas)),
  );
  await tester.tap(find.text('Gerar'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cota diária (429) avisa sem oferecer tentar de novo', (
    tester,
  ) async {
    await _gerar(tester, [const ApiException(_avisoCota, statusCode: 429)]);

    expect(find.text('Limite diário atingido'), findsOneWidget);
    expect(find.text(_avisoCota), findsOneWidget);
    expect(find.text('Tentar novamente'), findsNothing);

    await tester.tap(find.text('Entendi'));
    await tester.pumpAndSettle();
    expect(find.text('desistiu'), findsOneWidget);
  });

  testWidgets('IA ocupada (503) mostra o aviso e permite tentar de novo', (
    tester,
  ) async {
    await _gerar(tester, [
      const ApiException(_avisoRajada, statusCode: 503),
      'gerado',
    ]);

    expect(find.text(_avisoRajada), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('gerado'), findsOneWidget);
  });

  testWidgets('falha da IA (502) continua com a mensagem própria', (
    tester,
  ) async {
    await _gerar(tester, [
      const ApiException('detalhe técnico', statusCode: 502),
    ]);

    expect(find.text(ApiException.mensagemFalhaIa), findsOneWidget);
    expect(find.text('detalhe técnico'), findsNothing);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });
}
