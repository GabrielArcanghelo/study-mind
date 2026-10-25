import 'package:flutter/material.dart';

import '../../../../core/utils/datas.dart';
import '../../data/models/flashcard.dart';

/// Flashcard na lista do assunto: mostra a pergunta e, ao expandir, a resposta.
class ItemFlashcard extends StatelessWidget {
  const ItemFlashcard({super.key, required this.flashcard, required this.hoje});

  final Flashcard flashcard;

  /// Dia do aluno, calculado uma vez pela lista inteira.
  final DataCalendario hoje;

  String get _situacao {
    final data = flashcard.proximaRevisao;
    if (data == hoje) return 'Revisar hoje';
    if (flashcard.pendenteEm(hoje))
      return 'Revisão atrasada (desde ${data.formatar()})';
    return 'Próxima revisão: ${data.formatar()}';
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final pendente = flashcard.pendenteEm(hoje);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        // Sem as linhas que o ExpansionTile desenha ao abrir.
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Icon(
          pendente ? Icons.notifications_active_outlined : Icons.style_outlined,
          color: pendente ? tema.colorScheme.primary : null,
        ),
        title: Text(flashcard.pergunta),
        subtitle: Text(_situacao),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text('Resposta', style: tema.textTheme.labelLarge),
          const SizedBox(height: 4),
          SelectableText(flashcard.resposta),
        ],
      ),
    );
  }
}
