import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../providers/sessoes_provider.dart';
import 'cartao_em_andamento.dart';
import 'folha_estudar_agora.dart';

/// Topo do Início: cartão azul de destaque com "Estudar agora" ou, se já
/// houver uma sessão em andamento, o cartão dela (1 clique para voltar ao
/// timer).
///
/// Enquanto o contexto carrega ou se ele falhar, o botão continua disponível:
/// a folha mostra os assuntos e o back-end recusa (409) uma segunda sessão.
class BotaoEstudarAgora extends ConsumerWidget {
  const BotaoEstudarAgora({super.key, this.horizontal = false});

  /// Texto e botão lado a lado (telas largas).
  final bool horizontal;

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

    return _CartaoEstudarAgora(horizontal: horizontal);
  }
}

/// Cartão de destaque (o único da tela) com o botão branco "Estudar agora".
///
/// A versão do design mostra uma "Sugestão de hoje" (matéria de menor
/// domínio + cards vencendo); isso exige lógica nova e ainda não foi feito.
class _CartaoEstudarAgora extends StatelessWidget {
  const _CartaoEstudarAgora({required this.horizontal});

  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final tema = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.primaria,
        borderRadius: BorderRadius.circular(AppRaios.folha - 4),
      ),
      child: Builder(
        builder: (context) {
          final textos = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'PRONTO PARA ESTUDAR?',
                style: tema.textTheme.labelSmall?.copyWith(
                  color: c.noPrimaria.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Escolha um assunto e comece',
                style: tema.textTheme.titleLarge?.copyWith(
                  color: c.noPrimaria,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'O cronômetro começa na hora.',
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: c.noPrimaria.withValues(alpha: 0.88),
                ),
              ),
            ],
          );
          final botao = FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: c.noPrimaria,
              foregroundColor: c.primariaTextoSuave,
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(horizontal: 22),
            ),
            onPressed: () => abrirEstudarAgora(context),
            icon: const Icon(AppIcones.estudarAgora, size: 22),
            label: const Text('Estudar agora'),
          );
          if (horizontal) {
            return Row(
              children: [
                Expanded(child: textos),
                const SizedBox(width: 16),
                botao,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [textos, const SizedBox(height: 16), botao],
          );
        },
      ),
    );
  }
}
