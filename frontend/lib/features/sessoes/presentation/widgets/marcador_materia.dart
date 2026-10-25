import 'package:flutter/material.dart';

import '../../../materias/presentation/widgets/seletor_cor.dart';
import '../../providers/sessoes_provider.dart';

/// "● Matéria — Assunto", com a cor da matéria. Sem assunto (não informado
/// ou excluído), não mostra nada.
class MarcadorMateria extends StatelessWidget {
  const MarcadorMateria({super.key, required this.assunto});

  final AssuntoDoCatalogo? assunto;

  @override
  Widget build(BuildContext context) {
    final assunto = this.assunto;
    if (assunto == null) return const SizedBox.shrink();
    final tema = Theme.of(context);
    final cor = corDeHex(assunto.materiaCor) ?? tema.colorScheme.primary;

    return Row(
      children: [
        Icon(Icons.circle, size: 10, color: cor),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '${assunto.materiaNome} — ${assunto.assuntoNome}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tema.textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
