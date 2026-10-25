import 'package:flutter/material.dart';

import '../../core/theme/app_medidas.dart';
import '../../core/theme/nivel_dominio.dart';

/// Etiqueta em forma de pílula (padding 5×10, texto 12/700). As cores vêm
/// dos mapas de estado (`coresDaSituacao`, `coresDoNivel`).
class EtiquetaStatus extends StatelessWidget {
  const EtiquetaStatus({
    super.key,
    required this.texto,
    required this.cores,
    this.icone,
  });

  final String texto;
  final CoresEtiqueta cores;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: cores.texto,
      fontWeight: FontWeight.w700,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cores.fundo,
        borderRadius: BorderRadius.circular(AppRaios.pilula),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icone != null) ...[
              Icon(icone, size: 14, color: cores.texto),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                texto,
                style: estilo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
