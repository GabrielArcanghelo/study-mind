import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:study_mind/features/chat/data/models/mensagem_chat.dart';
import 'package:study_mind/features/chat/presentation/widgets/bolha_mensagem.dart';

MensagemChat _mensagem(
  PapelMensagem papel,
  String texto, {
  int? questionario,
}) => MensagemChat(
  id: 1,
  papel: papel,
  conteudo: texto,
  idQuestionarioGerado: questionario,
  criadoEm: DateTime.utc(2026, 10, 14, 15, 30),
);

Widget _app(Widget filho) => MaterialApp(home: Scaffold(body: filho));

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('resposta da IA é renderizada como Markdown', (tester) async {
    await tester.pumpWidget(
      _app(
        BolhaMensagem(
          mensagem: _mensagem(
            PapelMensagem.assistente,
            '**Frações** são partes',
          ),
        ),
      ),
    );

    expect(find.byType(MarkdownBody), findsOneWidget);
    // Sem os asteriscos: o negrito foi interpretado.
    expect(find.textContaining('**', findRichText: true), findsNothing);
    // 15:30 UTC = 12:30 no horário do aluno (UTC-3).
    expect(find.text('12:30'), findsOneWidget);
  });

  testWidgets('mensagem do aluno é texto simples', (tester) async {
    await tester.pumpWidget(
      _app(
        BolhaMensagem(
          mensagem: _mensagem(PapelMensagem.usuario, '**não é markdown**'),
        ),
      ),
    );

    expect(find.byType(MarkdownBody), findsNothing);
    expect(find.text('**não é markdown**'), findsOneWidget);
  });

  testWidgets('botão abre o questionário gerado com o id da mensagem', (
    tester,
  ) async {
    int? aberto;
    await tester.pumpWidget(
      _app(
        BolhaMensagem(
          mensagem: _mensagem(
            PapelMensagem.assistente,
            'Pronto!',
            questionario: 33,
          ),
          aoAbrirQuestionario: (id) => aberto = id,
        ),
      ),
    );

    await tester.tap(find.text('Abrir questionário'));

    expect(aberto, 33);
  });

  testWidgets('sem questionário nem flashcards, não há botões', (tester) async {
    await tester.pumpWidget(
      _app(
        BolhaMensagem(
          mensagem: _mensagem(PapelMensagem.assistente, 'Só uma explicação'),
        ),
      ),
    );

    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
  });

  testWidgets('mostra o botão de revisar com a quantidade salva', (
    tester,
  ) async {
    var revisou = false;
    await tester.pumpWidget(
      _app(
        BolhaMensagem(
          mensagem: _mensagem(PapelMensagem.assistente, 'Criei os cartões'),
          flashcardsCriados: 5,
          aoRevisarFlashcards: () => revisou = true,
        ),
      ),
    );

    await tester.tap(find.text('Revisar 5 flashcards salvos'));

    expect(revisou, isTrue);
  });
}
