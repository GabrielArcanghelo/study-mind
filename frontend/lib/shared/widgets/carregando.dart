import 'package:flutter/material.dart';

/// Indicador de carregamento centralizado, com mensagem opcional.
class Carregando extends StatelessWidget {
  const Carregando({super.key, this.mensagem});

  final String? mensagem;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (mensagem != null) ...[
            const SizedBox(height: 16),
            Text(mensagem!, textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}
