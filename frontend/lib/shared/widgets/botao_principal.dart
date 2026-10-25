import 'package:flutter/material.dart';

import '../../core/theme/cores_study_mind.dart';

/// Botão de ação principal (altura 52, raio 14, texto Jakarta 700). Enquanto
/// [carregando], mostra um indicador e fica desabilitado para evitar envio
/// duplicado.
///
/// [ia] pinta o botão de violeta: é a cor de tudo que a IA gera.
class BotaoPrincipal extends StatelessWidget {
  const BotaoPrincipal({
    super.key,
    required this.texto,
    required this.aoPressionar,
    this.carregando = false,
    this.icone,
    this.ia = false,
  });

  final String texto;
  final VoidCallback? aoPressionar;
  final bool carregando;

  /// Ícone opcional à esquerda do texto.
  final IconData? icone;
  final bool ia;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final estilo = ia
        ? FilledButton.styleFrom(backgroundColor: c.ia, foregroundColor: c.noIa)
        : null;
    final icone = this.icone;
    return FilledButton(
      style: estilo,
      onPressed: carregando ? null : aoPressionar,
      child: carregando
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: c.textoSuave,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icone != null) ...[
                  Icon(icone, size: 20),
                  const SizedBox(width: 10),
                ],
                Flexible(child: Text(texto, overflow: TextOverflow.ellipsis)),
              ],
            ),
    );
  }
}
