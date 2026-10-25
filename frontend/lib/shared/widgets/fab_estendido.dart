import 'package:flutter/material.dart';

import '../../core/theme/cores_study_mind.dart';

/// Botão flutuante estendido do design: altura 56, raio 18, e a única
/// sombra do app (0 6 16 na própria cor, 30%). [ia] deixa violeta, para
/// ações que geram conteúdo com IA.
class FabEstendido extends StatelessWidget {
  const FabEstendido({
    super.key,
    required this.rotulo,
    required this.icone,
    required this.aoPressionar,
    this.ia = false,
  });

  final String rotulo;
  final IconData icone;
  final VoidCallback? aoPressionar;
  final bool ia;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final cor = ia ? c.ia : c.primaria;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: cor.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: FloatingActionButton.extended(
        heroTag: null,
        backgroundColor: cor,
        foregroundColor: ia ? c.noIa : c.noPrimaria,
        onPressed: aoPressionar,
        icon: Icon(icone, size: 22),
        label: Text(rotulo),
      ),
    );
  }
}
