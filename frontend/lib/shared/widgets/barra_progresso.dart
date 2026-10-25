import 'package:flutter/material.dart';

import '../../core/theme/cores_study_mind.dart';

/// Barra de progresso arredondada: altura 8 em listas e 10 em destaques,
/// trilho neutro (ou no tom suave da cor) e preenchimento na cor do nível.
class BarraProgresso extends StatelessWidget {
  const BarraProgresso({
    super.key,
    required this.valor,
    required this.cor,
    this.trilho,
    this.altura = 8,
  });

  /// De 0 a 1 (valores fora disso são cortados). `null` = indeterminada.
  final double? valor;
  final Color cor;
  final Color? trilho;
  final double altura;

  @override
  Widget build(BuildContext context) {
    final raio = BorderRadius.circular(altura / 2);
    return ClipRRect(
      borderRadius: raio,
      child: LinearProgressIndicator(
        value: valor?.clamp(0, 1).toDouble(),
        minHeight: altura,
        color: cor,
        backgroundColor: trilho ?? context.coresSM.trilho,
        borderRadius: raio,
      ),
    );
  }
}
