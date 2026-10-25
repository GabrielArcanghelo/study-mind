import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../auth/providers/auth_provider.dart';

/// Inicial do nome do aluno num quadrado azul (o "G" do design).
class AvatarUsuario extends ConsumerWidget {
  const AvatarUsuario({super.key, this.tamanho = 44});

  final double tamanho;

  static String inicialDe(String? nome) {
    final limpo = nome?.trim() ?? '';
    return limpo.isEmpty ? '?' : limpo.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(authProvider);
    final nome = estado is AuthAutenticado ? estado.usuario.nome : null;
    final c = context.coresSM;
    return Container(
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.primaria,
        borderRadius: BorderRadius.circular(tamanho * 0.32),
      ),
      child: Text(
        inicialDe(nome),
        style: TextStyle(
          fontFamily: AppFontes.titulos,
          fontWeight: FontWeight.w700,
          fontSize: tamanho * 0.4,
          color: c.noPrimaria,
        ),
      ),
    );
  }
}
