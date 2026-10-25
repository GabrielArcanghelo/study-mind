import 'package:flutter/material.dart';

import '../../../../core/theme/app_medidas.dart';
import '../../../../core/utils/formatadores.dart';
import '../../../../shared/widgets/barra_progresso.dart';

/// Barra arredondada com o percentual ao lado (ex.: "72,5%"), ou o texto
/// [semValor] quando ainda não há coeficiente.
class BarraPercentual extends StatelessWidget {
  const BarraPercentual({
    super.key,
    required this.valor,
    required this.cor,
    required this.semValor,
    this.trilho,
    this.altura = 8,
    this.mostrarPercentual = true,
  });

  /// De 0 a 100 (acima de 100 a barra fica cheia), ou `null`.
  final double? valor;
  final Color cor;
  final String semValor;
  final Color? trilho;
  final double altura;
  final bool mostrarPercentual;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final valor = this.valor;
    if (valor == null) {
      return Text(semValor, style: tema.textTheme.bodySmall);
    }
    // Metas podem passar de 100%: a barra enche, o texto mostra o real.
    final barra = BarraProgresso(
      valor: valor / 100,
      cor: cor,
      trilho: trilho,
      altura: altura,
    );
    if (!mostrarPercentual) return barra;
    return Row(
      children: [
        Expanded(child: barra),
        const SizedBox(width: 12),
        SizedBox(
          width: 52,
          child: Text(
            '${Formatadores.percentual(valor)}%',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: AppFontes.titulos,
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: tema.colorScheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
