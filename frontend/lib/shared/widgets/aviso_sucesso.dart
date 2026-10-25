import 'package:flutter/material.dart';

import '../../core/theme/app_icones.dart';
import 'aviso_inline.dart';

/// Caixa de confirmação dentro de um formulário (ex.: "Senha redefinida!").
/// Irmã visual do `AvisoErro`, em verde (cor de conquista).
class AvisoSucesso extends StatelessWidget {
  const AvisoSucesso({super.key, required this.mensagem});

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    return AvisoInline(
      mensagem: mensagem,
      tipo: TipoAviso.sucesso,
      icone: AppIcones.sucesso,
    );
  }
}
