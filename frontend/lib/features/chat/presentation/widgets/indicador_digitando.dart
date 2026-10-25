import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/cores_study_mind.dart';
import 'bolha_mensagem.dart';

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
    final c = context.coresSM;
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        label: 'A IA está digitando',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(right: 10),
              child: AvatarIa(),
            ),
            Container(
              margin: const EdgeInsets.symmetric(vertical: 5),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: c.superficie,
                border: Border.all(color: c.borda),
                borderRadius: BorderRadius.circular(20),
              ),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [for (var i = 0; i < 3; i++) _ponto(c.ia, i)],
                ),
              ),
            ),
          ],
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
