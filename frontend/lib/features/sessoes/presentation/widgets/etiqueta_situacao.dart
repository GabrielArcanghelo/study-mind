import 'package:flutter/material.dart';

import '../../data/regras_sessao.dart';

/// Etiqueta colorida com a situação da sessão ("Atrasada", "Concluída"...).
class EtiquetaSituacao extends StatelessWidget {
  const EtiquetaSituacao({super.key, required this.situacao});

  final SituacaoSessao situacao;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final (fundo, texto) = switch (situacao) {
      SituacaoSessao.agendada || SituacaoSessao.cancelada => (
        cores.surfaceContainerHighest,
        cores.onSurfaceVariant,
      ),
      SituacaoSessao.horaDeComecar || SituacaoSessao.emAndamento => (
        cores.primaryContainer,
        cores.onPrimaryContainer,
      ),
      SituacaoSessao.tempoEsgotado || SituacaoSessao.concluida => (
        cores.tertiaryContainer,
        cores.onTertiaryContainer,
      ),
      SituacaoSessao.atrasada ||
      SituacaoSessao.limiteAtingido ||
      SituacaoSessao.perdida => (cores.errorContainer, cores.onErrorContainer),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          situacao.rotulo,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: texto),
        ),
      ),
    );
  }
}
