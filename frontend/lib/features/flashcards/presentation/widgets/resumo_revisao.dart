import 'package:flutter/material.dart';

import '../../../../shared/widgets/estado_vazio.dart';

/// Fim da sessão de revisão.
class ResumoRevisao extends StatelessWidget {
  const ResumoRevisao({
    super.key,
    required this.revisados,
    required this.lembrados,
    required this.aoVoltar,
  });

  final int revisados;
  final int lembrados;
  final VoidCallback aoVoltar;

  @override
  Widget build(BuildContext context) {
    final cards = revisados == 1 ? '1 card' : '$revisados cards';
    return EstadoVazio(
      icone: Icons.task_alt,
      titulo: 'Revisão concluída!',
      mensagem:
          'Você revisou $cards e lembrou de $lembrados. '
          'Os que você não lembrou voltam amanhã.',
      acao: FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size(120, 48)),
        onPressed: aoVoltar,
        child: const Text('Voltar'),
      ),
    );
  }
}
