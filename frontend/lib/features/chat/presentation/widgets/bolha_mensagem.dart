import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../../../../core/utils/datas.dart';
import '../../data/models/mensagem_chat.dart';

/// Bolha de uma mensagem. As respostas da IA são renderizadas como Markdown;
/// as do aluno, como texto simples (ele não escreve Markdown).
class BolhaMensagem extends StatelessWidget {
  const BolhaMensagem({
    super.key,
    required this.mensagem,
    this.flashcardsCriados = 0,
    this.aoAbrirQuestionario,
    this.aoRevisarFlashcards,
  });

  final MensagemChat mensagem;

  /// Flashcards que a IA salvou nesta resposta (0 = nenhum / desconhecido).
  final int flashcardsCriados;

  /// Chamado com o id do questionário que a IA gerou e salvou.
  final ValueChanged<int>? aoAbrirQuestionario;
  final VoidCallback? aoRevisarFlashcards;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    final doAssistente = mensagem.doAssistente;
    final idQuestionario = mensagem.idQuestionarioGerado;

    return Align(
      alignment: doAssistente ? Alignment.centerLeft : Alignment.centerRight,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: doAssistente
                ? cores.surfaceContainerHighest
                : cores.primaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (doAssistente)
                MarkdownBody(
                  data: mensagem.conteudo,
                  selectable: true,
                  styleSheet: MarkdownStyleSheet.fromTheme(tema).copyWith(
                    blockSpacing: 8,
                    codeblockDecoration: BoxDecoration(
                      color: cores.surfaceContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                )
              else
                SelectableText(
                  mensagem.conteudo,
                  style: TextStyle(color: cores.onPrimaryContainer),
                ),
              if (doAssistente &&
                  (idQuestionario != null || flashcardsCriados > 0)) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (idQuestionario != null)
                      FilledButton.tonalIcon(
                        onPressed: aoAbrirQuestionario == null
                            ? null
                            : () => aoAbrirQuestionario!(idQuestionario),
                        icon: const Icon(Icons.quiz_outlined),
                        label: const Text('Abrir questionário'),
                      ),
                    if (flashcardsCriados > 0)
                      OutlinedButton.icon(
                        onPressed: aoRevisarFlashcards,
                        icon: const Icon(Icons.style_outlined),
                        label: Text(
                          flashcardsCriados == 1
                              ? 'Revisar flashcard salvo'
                              : 'Revisar $flashcardsCriados flashcards salvos',
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 4),
              Text(
                Datas.formatarHora(mensagem.criadoEm),
                style: tema.textTheme.labelSmall?.copyWith(
                  color: cores.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
