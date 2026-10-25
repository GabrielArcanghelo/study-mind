import 'package:flutter/material.dart';

import '../../data/models/sequencia.dart';

/// Texto de situação da sequência. Função pura, para poder ser testada.
String mensagemDaSequencia(Sequencia sequencia) {
  if (sequencia.estudouHoje) return 'Você já estudou hoje. Continue assim!';
  if (sequencia.emRisco) {
    final dias = sequencia.atual == 1 ? '1 dia' : '${sequencia.atual} dias';
    return 'Estude hoje para não perder sua sequência de $dias.';
  }
  return 'Revise um flashcard ou responda um questionário para começar '
      'uma sequência.';
}

/// Destaque do topo da aba Início: dias seguidos de estudo.
class CartaoSequencia extends StatelessWidget {
  const CartaoSequencia({super.key, required this.sequencia});

  final Sequencia sequencia;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    final ativa = sequencia.atual > 0;
    final emRisco = sequencia.emRisco;

    final fundo = emRisco ? cores.errorContainer : cores.primaryContainer;
    final texto = emRisco ? cores.onErrorContainer : cores.onPrimaryContainer;

    return Card(
      margin: EdgeInsets.zero,
      color: fundo,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.local_fire_department,
                  size: 48,
                  // Apagado quando não há sequência ativa.
                  color: ativa
                      ? Colors.deepOrange
                      : texto.withValues(alpha: 0.4),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${sequencia.atual}',
                        style: tema.textTheme.displaySmall?.copyWith(
                          color: texto,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        sequencia.atual == 1 ? 'dia seguido' : 'dias seguidos',
                        style: tema.textTheme.titleMedium?.copyWith(
                          color: texto,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Recorde',
                      style: tema.textTheme.labelMedium?.copyWith(color: texto),
                    ),
                    Text(
                      sequencia.maior == 1
                          ? '1 dia'
                          : '${sequencia.maior} dias',
                      style: tema.textTheme.titleMedium?.copyWith(color: texto),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (emRisco) ...[
                  Icon(Icons.warning_amber_rounded, color: texto),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    mensagemDaSequencia(sequencia),
                    style: tema.textTheme.bodyMedium?.copyWith(color: texto),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
