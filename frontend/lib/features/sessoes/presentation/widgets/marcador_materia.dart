import 'package:flutter/material.dart';

import '../../../../core/theme/paleta_materias.dart';
import '../../providers/sessoes_provider.dart';

/// "● Matéria — Assunto", com o ponto na cor da matéria. Sem assunto (não
/// informado ou excluído), não mostra nada.
class MarcadorMateria extends StatelessWidget {
  const MarcadorMateria({super.key, required this.assunto, this.corTexto});

  final AssuntoDoCatalogo? assunto;

  /// Cor do texto (ex.: branco sobre o cartão azul de destaque).
  final Color? corTexto;

  @override
  Widget build(BuildContext context) {
    final assunto = this.assunto;
    if (assunto == null) return const SizedBox.shrink();
    final tema = Theme.of(context);
    final cor = context.coresMateria(assunto.materiaCor).cor;

    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '${assunto.materiaNome} — ${assunto.assuntoNome}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tema.textTheme.bodySmall?.copyWith(color: corTexto),
          ),
        ),
      ],
    );
  }
}
