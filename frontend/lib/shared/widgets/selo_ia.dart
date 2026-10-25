import 'package:flutter/material.dart';

import '../../core/theme/app_icones.dart';
import '../../core/theme/app_medidas.dart';
import '../../core/theme/cores_study_mind.dart';

/// Selo violeta "Gerada por IA" / "Gerado por IA": tudo o que a IA cria
/// leva essa marca.
class SeloIa extends StatelessWidget {
  const SeloIa({super.key, required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.iaSuave,
        borderRadius: BorderRadius.circular(AppRaios.pilula),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcones.ia, size: 13, color: c.iaTexto),
            const SizedBox(width: 5),
            Text(
              texto,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: c.iaTexto,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
