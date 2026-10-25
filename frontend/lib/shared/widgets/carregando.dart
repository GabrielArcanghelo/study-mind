import 'package:flutter/material.dart';

import '../../core/theme/cores_study_mind.dart';

/// Indicador de carregamento centralizado, com mensagem opcional.
class Carregando extends StatelessWidget {
  const Carregando({super.key, this.mensagem});

  final String? mensagem;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 36,
            child: CircularProgressIndicator(
              strokeWidth: 3.5,
              strokeCap: StrokeCap.round,
              color: c.primaria,
              backgroundColor: c.trilho,
            ),
          ),
          if (mensagem != null) ...[
            const SizedBox(height: 16),
            Text(
              mensagem!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: c.textoSuave,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
