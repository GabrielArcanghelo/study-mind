import 'package:flutter/material.dart';

import '../../data/models/questionario.dart';

/// Uma questão para responder: enunciado e alternativas (escolha única).
class CartaoQuestao extends StatelessWidget {
  const CartaoQuestao({
    super.key,
    required this.numero,
    required this.questao,
    required this.escolhida,
    required this.habilitado,
    required this.aoEscolher,
  });

  final int numero;
  final Questao questao;
  final String? escolhida;
  final bool habilitado;
  final ValueChanged<String> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Questão $numero', style: tema.textTheme.labelLarge),
                  const SizedBox(height: 4),
                  Text(questao.enunciado, style: tema.textTheme.titleMedium),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // O valor de cada opção é o TEXTO da alternativa, que é o que o
            // back-end compara com o gabarito.
            RadioGroup<String>(
              groupValue: escolhida,
              onChanged: (valor) {
                if (valor != null) aoEscolher(valor);
              },
              child: Column(
                children: [
                  for (final alternativa in questao.alternativas)
                    RadioListTile<String>(
                      value: alternativa,
                      enabled: habilitado,
                      title: Text(alternativa),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
