import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/botao_icone.dart';
import '../../providers/notificacoes_provider.dart';

/// Sino (botão quadrado) do topo do Início, com o contador de notificações não lidas.
class SinoNotificacoes extends ConsumerWidget {
  const SinoNotificacoes({super.key});

  /// A API devolve no máximo 50: com 50 não lidas pode haver mais.
  static const _teto = 50;

  static String rotulo(int naoLidas) =>
      naoLidas >= _teto ? '$_teto+' : '$naoLidas';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final naoLidas = ref.watch(contadorNaoLidasProvider);

    final c = context.coresSM;
    return BotaoIcone(
      icone: AppIcones.notificacoes,
      dica: naoLidas > 0
          ? 'Notificações ($naoLidas não lidas)'
          : 'Notificações',
      aoPressionar: () => context.push(Rotas.notificacoes),
      // Laranja escuro: tom de "lembrete" com contraste para o número branco.
      selo: Badge(
        isLabelVisible: naoLidas > 0,
        backgroundColor: c.chamaTexto,
        textColor: c.superficie,
        label: Text(rotulo(naoLidas)),
      ),
    );
  }
}
