import 'package:flutter/material.dart';

import '../../core/theme/app_medidas.dart';
import '../../core/theme/cores_study_mind.dart';

/// Botão de ícone quadrado (44×44, raio 14, fundo branco com borda), usado
/// no topo das telas: voltar, editar, histórico, notificações.
///
/// A área de toque é de 48×48, mesmo com o desenho de 44.
class BotaoIcone extends StatelessWidget {
  const BotaoIcone({
    super.key,
    required this.icone,
    required this.dica,
    required this.aoPressionar,
    this.cor,
    this.selo,
  });

  final IconData icone;

  /// Texto do tooltip e do leitor de tela.
  final String dica;
  final VoidCallback? aoPressionar;
  final Color? cor;

  /// Selo no canto (ex.: contador de notificações não lidas).
  final Widget? selo;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final raio = BorderRadius.circular(AppRaios.campo);
    return Tooltip(
      message: dica,
      child: Semantics(
        button: true,
        label: dica,
        child: SizedBox.square(
          dimension: 48,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Material(
                color: c.superficie,
                shape: RoundedRectangleBorder(
                  borderRadius: raio,
                  side: BorderSide(color: c.borda),
                ),
                child: InkWell(
                  borderRadius: raio,
                  onTap: aoPressionar,
                  child: SizedBox.square(
                    dimension: 44,
                    child: Icon(icone, size: 20, color: cor ?? c.texto2),
                  ),
                ),
              ),
              if (selo != null) Positioned(top: 2, right: 2, child: selo!),
            ],
          ),
        ),
      ),
    );
  }
}
