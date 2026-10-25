import 'package:flutter/material.dart';

/// Aviso amigável de limite diário atingido (429). Não é uma falha: é uma
/// regra do app, por isso usa cores neutras e não as de erro.
class AvisoLimiteDiario extends StatelessWidget {
  const AvisoLimiteDiario({super.key, required this.mensagem});

  /// Texto do back-end ("Você atingiu o limite de N mensagens por dia...").
  final String mensagem;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cores.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.hourglass_bottom, color: cores.onTertiaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              mensagem,
              style: TextStyle(color: cores.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
