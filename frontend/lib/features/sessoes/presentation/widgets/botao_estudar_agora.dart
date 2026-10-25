import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../providers/sessoes_provider.dart';
import 'cartao_em_andamento.dart';
import 'folha_estudar_agora.dart';

/// Topo do Início: "Estudar agora" ou, se já houver uma sessão em andamento,
/// o cartão dela (1 clique para voltar ao timer).
///
/// Enquanto o contexto carrega ou se ele falhar, o botão continua disponível:
/// a folha mostra os assuntos e o back-end recusa (409) uma segunda sessão.
class BotaoEstudarAgora extends ConsumerWidget {
  const BotaoEstudarAgora({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final emAndamento = ref
        .watch(contextoEstudarAgoraProvider)
        .value
        ?.sessaoEmAndamento;

    if (emAndamento != null) {
      // Só serve para mostrar a matéria; se falhar, o cartão aparece sem ela.
      final catalogo = ref.watch(catalogoAssuntosProvider).value;
      return CartaoEmAndamento(
        sessao: emAndamento,
        assunto: catalogo?.assunto(emAndamento.idAssunto),
        aoTocar: () => context.go(Rotas.sessao(emAndamento.id)),
      );
    }

    return FilledButton.icon(
      style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
      onPressed: () => abrirEstudarAgora(context),
      icon: const Icon(Icons.play_circle_outline),
      label: const Text('Estudar agora'),
    );
  }
}
