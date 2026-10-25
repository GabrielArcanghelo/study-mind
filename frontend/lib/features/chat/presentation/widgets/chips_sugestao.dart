import 'package:flutter/material.dart';

import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';

/// Atalhos de perguntas acima do campo (US10): a IA cruza metas, desempenho
/// e agenda para sugerir ajustes. Tocar envia o texto como uma mensagem comum.
///
/// Só aparecem com o envio liberado e o campo vazio: assim um chip nunca
/// apaga o que o aluno digitou.
class ChipsSugestao extends StatelessWidget {
  const ChipsSugestao({
    super.key,
    required this.controller,
    required this.habilitado,
    required this.aoEscolher,
  });

  static const sugestoes = [
    'Ajuste meu cronograma',
    'Como estão minhas metas?',
  ];

  /// O mesmo controller do [CampoMensagem].
  final TextEditingController controller;

  /// `false` enquanto a IA responde ou quando o limite diário foi atingido.
  final bool habilitado;
  final ValueChanged<String> aoEscolher;

  @override
  Widget build(BuildContext context) {
    if (!habilitado) return const SizedBox.shrink();

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, valor, _) => valor.text.trim().isEmpty
          ? _Chips(aoEscolher: aoEscolher)
          : const SizedBox.shrink(),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips({required this.aoEscolher});

  final ValueChanged<String> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final estiloTexto = Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: c.iaTexto, fontSize: 13, fontWeight: FontWeight.w600);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
        AppEspacos.margemTela,
        0,
        AppEspacos.margemTela,
        10,
      ),
      child: Row(
        children: [
          for (final texto in ChipsSugestao.sugestoes) ...[
            OutlinedButton(
              onPressed: () => aoEscolher(texto),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: AppEspacos.md),
                backgroundColor: c.superficie,
                foregroundColor: c.iaTexto,
                side: BorderSide(color: c.ia.withValues(alpha: 0.3)),
                shape: const StadiumBorder(),
                textStyle: estiloTexto,
              ),
              child: Text(texto),
            ),
            const SizedBox(width: AppEspacos.sm),
          ],
        ],
      ),
    );
  }
}
