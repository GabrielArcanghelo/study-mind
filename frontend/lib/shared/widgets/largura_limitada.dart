import 'package:flutter/material.dart';

/// Centraliza o conteúdo e limita sua largura, para formulários não ficarem
/// esticados em telas largas (navegador). No celular ocupa a tela toda.
class LarguraLimitada extends StatelessWidget {
  const LarguraLimitada({
    super.key,
    required this.child,
    this.larguraMaxima = 420,
  });

  final Widget child;
  final double larguraMaxima;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: larguraMaxima),
        child: child,
      ),
    );
  }
}
