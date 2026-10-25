import 'package:flutter/material.dart';

import '../../core/theme/app_medidas.dart';

/// Logo do Study Mind: um "S" de traço contínuo com uma faísca, sobre um
/// quadrado de cantos arredondados (raio ≈ 28% do lado).
///
/// O traço é o mesmo do SVG do design (`fonte-html/Main.dc.html`), desenhado
/// com `CustomPainter`. Assim não precisamos de pacote nem de imagem, e o
/// logo fica nítido em qualquer tamanho.
class LogoStudyMind extends StatelessWidget {
  const LogoStudyMind({
    super.key,
    this.tamanho = 40,
    required this.fundo,
    required this.traco,
  });

  final double tamanho;
  final Color fundo;
  final Color traco;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Study Mind',
      image: true,
      child: Container(
        width: tamanho,
        height: tamanho,
        decoration: BoxDecoration(
          color: fundo,
          borderRadius: BorderRadius.circular(tamanho * 0.28),
        ),
        padding: EdgeInsets.all(tamanho * 0.15),
        child: CustomPaint(painter: _PintorLogo(traco)),
      ),
    );
  }
}

/// Logo + nome "Study Mind" lado a lado (menu lateral, cabeçalhos).
class MarcaStudyMind extends StatelessWidget {
  const MarcaStudyMind({
    super.key,
    required this.fundoLogo,
    required this.tracoLogo,
    required this.corTexto,
    this.tamanho = 40,
  });

  final Color fundoLogo;
  final Color tracoLogo;
  final Color corTexto;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        LogoStudyMind(tamanho: tamanho, fundo: fundoLogo, traco: tracoLogo),
        SizedBox(width: tamanho * 0.25),
        Text(
          'Study Mind',
          style: TextStyle(
            fontFamily: AppFontes.titulos,
            fontWeight: FontWeight.w800,
            fontSize: tamanho * 0.48,
            letterSpacing: -0.3,
            color: corTexto,
          ),
        ),
      ],
    );
  }
}

class _PintorLogo extends CustomPainter {
  _PintorLogo(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    // O SVG original usa uma caixa de 24×24.
    final escala = size.shortestSide / 24;
    canvas.scale(escala);
    final pincel = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final s = Path()
      ..moveTo(16, 8.8)
      ..relativeCubicTo(-0.9, -1.5, -2.4, -2.3, -4.2, -2.3)
      ..relativeCubicTo(-2.5, 0, -4, 1.4, -4, 3.2)
      ..relativeCubicTo(0, 4, 8.6, 2.6, 8.6, 6.6)
      ..relativeCubicTo(0, 1.9, -1.7, 3.2, -4.2, 3.2)
      ..relativeCubicTo(-2, 0, -3.6, -0.9, -4.6, -2.5);
    final faisca = Path()
      ..moveTo(19, 3.5)
      ..relativeLineTo(0, 3)
      ..moveTo(17.5, 5)
      ..relativeLineTo(3, 0);

    canvas
      ..drawPath(s, pincel)
      ..drawPath(faisca, pincel);
  }

  @override
  bool shouldRepaint(_PintorLogo antigo) => antigo.cor != cor;
}
