import 'package:flutter/material.dart';

import '../../data/models/qualidade_revisao.dart';

/// Os 4 botões de avaliação depois de ver a resposta.
/// `Wrap` quebra a linha em telas estreitas (celular).
class BotoesQualidade extends StatelessWidget {
  const BotoesQualidade({
    super.key,
    required this.habilitado,
    required this.aoEscolher,
  });

  final bool habilitado;
  final ValueChanged<QualidadeRevisao> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Como foi lembrar desta resposta?'),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final qualidade in QualidadeRevisao.values)
              FilledButton.tonal(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(96, 48),
                  backgroundColor: qualidade.lembrou
                      ? null
                      : cores.errorContainer,
                  foregroundColor: qualidade.lembrou
                      ? null
                      : cores.onErrorContainer,
                ),
                onPressed: habilitado ? () => aoEscolher(qualidade) : null,
                child: Text(qualidade.rotulo),
              ),
          ],
        ),
      ],
    );
  }
}
