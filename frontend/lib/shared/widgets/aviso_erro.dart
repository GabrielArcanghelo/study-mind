import 'package:flutter/material.dart';

import '../../core/theme/app_icones.dart';
import 'aviso_inline.dart';

/// Caixa de erro dentro de um formulário (ex.: "Email ou senha inválidos.").
class AvisoErro extends StatelessWidget {
  const AvisoErro({super.key, required this.mensagem});

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    return AvisoInline(
      mensagem: mensagem,
      tipo: TipoAviso.erro,
      icone: AppIcones.erro,
    );
  }
}
