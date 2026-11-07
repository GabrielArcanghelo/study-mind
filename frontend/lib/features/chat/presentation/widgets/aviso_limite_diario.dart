import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../shared/widgets/aviso_inline.dart';

/// Aviso amigável de limite diário atingido (429). Não é uma falha: é uma
/// regra do app, por isso usa o laranja de "atenção" e não o coral de erro.
class AvisoLimiteDiario extends StatelessWidget {
  const AvisoLimiteDiario({super.key, required this.mensagem});

  /// Texto do back-end ("Você atingiu o limite de N usos da IA por dia...").
  final String mensagem;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: AvisoInline(
        tipo: TipoAviso.atencao,
        icone: AppIcones.ampulheta,
        mensagem: mensagem,
      ),
    );
  }
}
