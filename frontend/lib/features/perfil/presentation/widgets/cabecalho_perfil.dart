import 'package:flutter/material.dart';

import '../../../auth/data/models/usuario.dart';

/// Topo do Perfil: inicial do nome num círculo, nome e e-mail.
class CabecalhoPerfil extends StatelessWidget {
  const CabecalhoPerfil({super.key, required this.usuario});

  final Usuario usuario;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final inicial = usuario.nome.trim().isEmpty
        ? '?'
        : usuario.nome.trim().characters.first.toUpperCase();

    return Column(
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: tema.colorScheme.primaryContainer,
          child: Text(
            inicial,
            style: tema.textTheme.headlineMedium?.copyWith(
              color: tema.colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          usuario.nome,
          style: tema.textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        Text(
          usuario.email,
          style: tema.textTheme.bodyMedium?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
