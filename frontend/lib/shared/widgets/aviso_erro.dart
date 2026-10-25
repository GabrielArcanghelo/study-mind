import 'package:flutter/material.dart';

/// Caixa de erro dentro de um formulário (ex.: "Email ou senha inválidos.").
class AvisoErro extends StatelessWidget {
  const AvisoErro({super.key, required this.mensagem});

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cores.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: cores.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              mensagem,
              style: TextStyle(color: cores.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
