import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../providers/notificacoes_provider.dart';

/// Sino do AppBar do Início, com o contador de notificações não lidas.
class SinoNotificacoes extends ConsumerWidget {
  const SinoNotificacoes({super.key});

  /// A API devolve no máximo 50: com 50 não lidas pode haver mais.
  static const _teto = 50;

  static String rotulo(int naoLidas) =>
      naoLidas >= _teto ? '$_teto+' : '$naoLidas';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final naoLidas = ref.watch(contadorNaoLidasProvider);

    return IconButton(
      tooltip: naoLidas > 0
          ? 'Notificações ($naoLidas não lidas)'
          : 'Notificações',
      onPressed: () => context.push(Rotas.notificacoes),
      icon: Badge(
        isLabelVisible: naoLidas > 0,
        label: Text(rotulo(naoLidas)),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}
