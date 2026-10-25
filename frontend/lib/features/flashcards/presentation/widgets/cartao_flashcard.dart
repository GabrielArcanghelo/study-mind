import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/cartao_revisao.dart';

/// Card da revisão que "vira" (gira no eixo Y) para mostrar a resposta.
class CartaoFlashcard extends StatelessWidget {
  const CartaoFlashcard({
    super.key,
    required this.cartao,
    required this.virado,
    required this.aoVirar,
  });

  final CartaoRevisao cartao;
  final bool virado;
  final VoidCallback aoVirar;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      // Chave por card: um card novo começa de frente, sem animar "desvirando".
      key: ValueKey(cartao.id),
      tween: Tween(end: virado ? math.pi : 0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      builder: (context, angulo, _) {
        final mostrandoVerso = angulo > math.pi / 2;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001) // perspectiva
            ..rotateY(angulo),
          child: mostrandoVerso
              // O verso é girado de novo para o texto não ficar espelhado.
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.rotationY(math.pi),
                  child: _Face(
                    rotulo: 'Resposta',
                    texto: cartao.resposta,
                    verso: true,
                  ),
                )
              : _Face(
                  rotulo: 'Pergunta',
                  texto: cartao.pergunta,
                  verso: false,
                  aoTocar: virado ? null : aoVirar,
                ),
        );
      },
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({
    required this.rotulo,
    required this.texto,
    required this.verso,
    this.aoTocar,
  });

  final String rotulo;
  final String texto;
  final bool verso;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    final corTexto = verso ? cores.onPrimaryContainer : cores.onSurface;

    return SizedBox.expand(
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: verso ? cores.primaryContainer : cores.surfaceContainerHighest,
        child: InkWell(
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  rotulo,
                  style: tema.textTheme.labelLarge?.copyWith(color: corTexto),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Text(
                        texto,
                        textAlign: TextAlign.center,
                        style: tema.textTheme.titleLarge?.copyWith(
                          color: corTexto,
                        ),
                      ),
                    ),
                  ),
                ),
                if (aoTocar != null)
                  Text(
                    'Toque para ver a resposta',
                    style: tema.textTheme.bodySmall?.copyWith(color: corTexto),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
