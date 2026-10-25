import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';

/// Ícone do AppBar das quatro abas que abre o Perfil (1 toque de qualquer
/// aba). Substitui o menu de conta provisório do Bloco 1.
class BotaoPerfil extends StatelessWidget {
  const BotaoPerfil({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Perfil',
      icon: const Icon(Icons.account_circle_outlined),
      onPressed: () => context.push(Rotas.perfil),
    );
  }
}
