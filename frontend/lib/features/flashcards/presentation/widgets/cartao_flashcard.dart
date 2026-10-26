import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/selo_ia.dart';
import '../../data/models/cartao_revisao.dart';

/// Card da revisão que "vira" (gira no eixo Y) para mostrar a resposta.
///
/// Frente: selo da IA, "PERGUNTA" e o enunciado. Verso: a pergunta menor,
/// a "RESPOSTA" em destaque e a dica sobre a avaliação honesta (SM-2).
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
                  child: _Face(cartao: cartao, verso: true),
                )
              : _Face(
                  cartao: cartao,
                  verso: false,
                  aoTocar: virado ? null : aoVirar,
                ),
        );
      },
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({required this.cartao, required this.verso, this.aoTocar});

  final CartaoRevisao cartao;
  final bool verso;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final raio = BorderRadius.circular(AppRaios.folha);

    return SizedBox.expand(
      child: Material(
        color: c.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: raio,
          side: BorderSide(color: c.borda),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const SeloIa(texto: 'Gerado por IA'),
                    const Spacer(),
                    Text('Revisão de hoje', style: tema.textTheme.bodySmall),
                  ],
                ),
                const SizedBox(height: 22),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PERGUNTA', style: tema.textTheme.labelSmall),
                        const SizedBox(height: 8),
                        Text(
                          cartao.pergunta,
                          style: verso
                              ? tema.textTheme.titleLarge
                              : tema.textTheme.headlineSmall?.copyWith(
                                  fontSize: 25,
                                ),
                        ),
                        if (verso) ...[
                          const Divider(height: 36),
                          Text(
                            'RESPOSTA',
                            style: tema.textTheme.labelSmall?.copyWith(
                              color: c.primaria,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            cartao.resposta,
                            style: tema.textTheme.bodyLarge?.copyWith(
                              fontSize: 17,
                              height: 1.6,
                              color: c.texto2,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (verso)
                  const _DicaAvaliacao()
                else if (aoTocar != null)
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          AppIcones.virarCartao,
                          size: 16,
                          color: c.textoSuave,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Toque para ver a resposta',
                          style: tema.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DicaAvaliacao extends StatelessWidget {
  const _DicaAvaliacao();

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.fundo,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcones.info, size: 18, color: c.textoSuave),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Seja honesto na avaliação: é ela que define quando este card '
              'volta (SM-2).',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: c.texto2),
            ),
          ),
        ],
      ),
    );
  }
}
