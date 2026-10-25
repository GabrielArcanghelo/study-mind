import 'package:flutter/material.dart';

/// Caixa de confirmação dentro de um formulário (ex.: "Senha redefinida!").
/// Irmã visual do `AvisoErro`, com as cores primárias do tema.
class AvisoSucesso extends StatelessWidget {
  const AvisoSucesso({super.key, required this.mensagem});

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cores.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: cores.onPrimaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              mensagem,
              style: TextStyle(color: cores.onPrimaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
