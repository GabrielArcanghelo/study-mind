import 'package:flutter/material.dart';

import '../../../../core/utils/datas.dart';
import '../../data/models/notificacao.dart';

/// Uma notificação na lista. As novas (não lidas antes desta visita) ficam
/// em destaque, com título em negrito e um ponto.
class CartaoNotificacao extends StatelessWidget {
  const CartaoNotificacao({
    super.key,
    required this.notificacao,
    this.nova = false,
    this.aoTocar,
  });

  final Notificacao notificacao;
  final bool nova;

  /// `null` quando a notificação não leva a lugar nenhum (sem sessão).
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    final visual = _visualDe(notificacao.tipo, cores);
    final momento = notificacao.momento;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: nova ? cores.secondaryContainer.withValues(alpha: 0.5) : null,
      child: ListTile(
        onTap: aoTocar,
        isThreeLine: true,
        leading: CircleAvatar(
          backgroundColor: visual.fundo,
          foregroundColor: visual.frente,
          child: Icon(visual.icone),
        ),
        title: Text(
          notificacao.titulo,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: nova ? const TextStyle(fontWeight: FontWeight.bold) : null,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(notificacao.corpo),
            if (momento != null) ...[
              const SizedBox(height: 4),
              Text(
                Datas.formatarDataHora(momento),
                style: tema.textTheme.labelSmall?.copyWith(
                  color: cores.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
        trailing: nova
            ? Semantics(
                label: 'Nova',
                child: Icon(Icons.circle, size: 12, color: cores.primary),
              )
            : (aoTocar != null ? const Icon(Icons.chevron_right) : null),
      ),
    );
  }

  ({IconData icone, Color fundo, Color frente}) _visualDe(
    TipoNotificacao tipo,
    ColorScheme cores,
  ) {
    return switch (tipo) {
      TipoNotificacao.lembrete => (
        icone: Icons.alarm,
        fundo: cores.primaryContainer,
        frente: cores.onPrimaryContainer,
      ),
      TipoNotificacao.atrasada => (
        icone: Icons.schedule,
        fundo: cores.tertiaryContainer,
        frente: cores.onTertiaryContainer,
      ),
      TipoNotificacao.perdida => (
        icone: Icons.event_busy,
        fundo: cores.errorContainer,
        frente: cores.onErrorContainer,
      ),
      TipoNotificacao.sequenciaEmRisco => (
        icone: Icons.local_fire_department,
        fundo: cores.tertiaryContainer,
        frente: cores.onTertiaryContainer,
      ),
      TipoNotificacao.teste || TipoNotificacao.desconhecido => (
        icone: Icons.notifications_none,
        fundo: cores.surfaceContainerHighest,
        frente: cores.onSurfaceVariant,
      ),
    };
  }
}
