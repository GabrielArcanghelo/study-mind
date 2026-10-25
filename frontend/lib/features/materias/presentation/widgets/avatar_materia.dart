import 'package:flutter/material.dart';

import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/paleta_materias.dart';

/// Inicial da matéria num quadrado no tom claro da cor dela.
class AvatarMateria extends StatelessWidget {
  const AvatarMateria({
    super.key,
    required this.nome,
    required this.cor,
    this.tamanho = 44,
  });

  final String nome;

  /// `#RRGGBB` gravado.
  final String? cor;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final cores = context.coresMateria(cor);
    final limpo = nome.trim();
    return Container(
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: cores.tomClaro,
        borderRadius: BorderRadius.circular(AppRaios.icone + 1),
      ),
      child: Text(
        limpo.isEmpty ? '?' : limpo.characters.first.toUpperCase(),
        style: TextStyle(
          fontFamily: AppFontes.titulos,
          fontWeight: FontWeight.w700,
          fontSize: tamanho * 0.4,
          color: cores.texto,
        ),
      ),
    );
  }
}
