import 'package:flutter/material.dart';

import '../../core/theme/cores_study_mind.dart';

/// Botão de escolha das folhas de geração com IA (atalhos de quantidade,
/// nível de dificuldade e formato das alternativas): selecionado em
/// `iaSuave`/`iaTexto` com borda `ia`.
class BotaoOpcao extends StatelessWidget {
  const BotaoOpcao({
    super.key,
    required this.rotulo,
    required this.selecionado,
    required this.aoTocar,
  });

  final String rotulo;
  final bool selecionado;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: EdgeInsets.zero,
        backgroundColor: selecionado ? c.iaSuave : c.superficie,
        foregroundColor: selecionado ? c.iaTexto : c.texto2,
        side: BorderSide(
          color: selecionado ? c.ia : c.borda,
          width: selecionado ? 1.5 : 1,
        ),
      ),
      onPressed: aoTocar,
      child: Text(rotulo),
    );
  }
}
