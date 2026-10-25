import 'package:flutter/material.dart';

import '../../core/theme/cores_study_mind.dart';

/// Rótulo **acima** do campo (13, 600, `texto2`), como no design, em vez do
/// rótulo flutuante do Material. O campo em si continua um `TextFormField`
/// com as mesmas validações.
class CampoComRotulo extends StatelessWidget {
  const CampoComRotulo({
    super.key,
    required this.rotulo,
    required this.child,
    this.complemento,
  });

  final String rotulo;
  final Widget child;

  /// Texto ou widget à direita do rótulo (ex.: contador, "opcional").
  final Widget? complemento;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme.bodySmall?.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: context.coresSM.texto2,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Row(
            children: [
              Expanded(child: Text(rotulo, style: estilo)),
              ?complemento,
            ],
          ),
        ),
        child,
      ],
    );
  }
}
