import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Três pontos pulsando: a IA está escrevendo a resposta.
class IndicadorDigitando extends StatefulWidget {
  const IndicadorDigitando({super.key});

  @override
  State<IndicadorDigitando> createState() => _IndicadorDigitandoState();
}

class _IndicadorDigitandoState extends State<IndicadorDigitando>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        label: 'A IA está digitando',
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: cores.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++) _ponto(cores.onSurfaceVariant, i),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Cada ponto está defasado em 1/3 do ciclo, formando uma "onda".
  Widget _ponto(Color cor, int indice) {
    final fase = (_controller.value - indice / 3) % 1.0;
    final opacidade = 0.3 + 0.7 * math.sin(fase * math.pi).abs();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Opacity(
        opacity: opacidade,
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
