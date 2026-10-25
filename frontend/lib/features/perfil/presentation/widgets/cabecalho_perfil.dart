import 'package:flutter/material.dart';

import '../../../../core/theme/cores_study_mind.dart';
import '../../../auth/data/models/usuario.dart';
import 'avatar_usuario.dart';

/// Topo do Perfil: inicial do nome num quadrado azul, nome e e-mail.
class CabecalhoPerfil extends StatelessWidget {
  const CabecalhoPerfil({super.key, required this.usuario});

  final Usuario usuario;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Row(
      children: [
        const AvatarUsuario(tamanho: 72),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(usuario.nome, style: tema.textTheme.headlineSmall),
              Text(
                usuario.email,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: context.coresSM.textoSuave,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
