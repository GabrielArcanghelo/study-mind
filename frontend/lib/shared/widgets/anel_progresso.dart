import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_medidas.dart';

/// Anel de progresso com ponta arredondada e o conteúdo no centro
/// (normalmente o percentual em Plus Jakarta Sans 700).
class AnelProgresso extends StatelessWidget {
  const AnelProgresso({
    super.key,
    required this.valor,
    required this.cor,
    required this.trilho,
    this.tamanho = 72,
    this.espessura = 8,
    this.centro,
  });

  /// De 0 a 1 (acima de 1 o anel fica cheio).
  final double valor;
  final Color cor;
  final Color trilho;
  final double tamanho;
  final double espessura;
  final Widget? centro;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: tamanho,
      child: CustomPaint(
        painter: _PintorAnel(
          valor: valor.clamp(0, 1).toDouble(),
          cor: cor,
          trilho: trilho,
          espessura: espessura,
        ),
        child: centro == null ? null : Center(child: centro),
      ),
    );
  }
}

/// Texto padrão do centro do anel: "60%".
class TextoDoAnel extends StatelessWidget {
  const TextoDoAnel(this.texto, {super.key, this.tamanho = 17, this.cor});

  final String texto;
  final double tamanho;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: TextStyle(
        fontFamily: AppFontes.titulos,
        fontWeight: FontWeight.w700,
        fontSize: tamanho,
        color: cor ?? Theme.of(context).colorScheme.onSurface,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class _PintorAnel extends CustomPainter {
  _PintorAnel({
    required this.valor,
    required this.cor,
    required this.trilho,
    required this.espessura,
  });

  final double valor;
  final Color cor;
  final Color trilho;
  final double espessura;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final raio = (size.shortestSide - espessura) / 2;
    final pincel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = espessura
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(centro, raio, pincel..color = trilho);
    if (valor <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: centro, radius: raio),
      -math.pi / 2,
      2 * math.pi * valor,
      false,
      pincel..color = cor,
    );
  }

  @override
  bool shouldRepaint(_PintorAnel antigo) =>
      antigo.valor != valor ||
      antigo.cor != cor ||
      antigo.trilho != trilho ||
      antigo.espessura != espessura;
}
