import 'package:flutter/material.dart';

import '../../../../core/utils/formatadores.dart';

/// Barra fina com o percentual ao lado (ex.: "72,5%"), ou o texto
/// [semValor] quando ainda não há coeficiente.
class BarraPercentual extends StatelessWidget {
  const BarraPercentual({
    super.key,
    required this.valor,
    required this.cor,
    required this.semValor,
  });

  /// De 0 a 100 (acima de 100 a barra fica cheia), ou `null`.
  final double? valor;
  final Color cor;
  final String semValor;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final valor = this.valor;
    if (valor == null) {
      return Text(semValor, style: tema.textTheme.bodySmall);
    }
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              // Metas podem passar de 100%: a barra enche, o texto mostra o real.
              value: (valor / 100).clamp(0, 1),
              minHeight: 8,
              color: cor,
              backgroundColor: tema.colorScheme.surfaceContainerHighest,
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 56,
          child: Text(
            '${Formatadores.percentual(valor)}%',
            textAlign: TextAlign.right,
            style: tema.textTheme.labelLarge,
          ),
        ),
      ],
    );
  }
}
