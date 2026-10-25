import 'package:flutter/material.dart';

/// Logo, nome do app e subtítulo no topo das telas de login e cadastro.
class CabecalhoAuth extends StatelessWidget {
  const CabecalhoAuth({super.key, required this.subtitulo});

  final String subtitulo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      children: [
        Icon(Icons.psychology_alt, size: 72, color: tema.colorScheme.primary),
        const SizedBox(height: 12),
        Text(
          'Study Mind',
          style: tema.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitulo,
          style: tema.textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
