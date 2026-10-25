import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_medidas.dart';
import 'avatar_usuario.dart';

/// Avatar no topo das quatro abas que abre o Perfil (1 toque de qualquer
/// aba). Substitui o menu de conta provisório do Bloco 1.
class BotaoPerfil extends StatelessWidget {
  const BotaoPerfil({super.key});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Perfil',
      child: Semantics(
        button: true,
        label: 'Perfil',
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRaios.campo),
                onTap: () => context.push(Rotas.perfil),
                child: const AvatarUsuario(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
