import 'package:flutter/material.dart';

/// Botão de ação principal. Enquanto [carregando], mostra um indicador
/// e fica desabilitado para evitar envio duplicado.
class BotaoPrincipal extends StatelessWidget {
  const BotaoPrincipal({
    super.key,
    required this.texto,
    required this.aoPressionar,
    this.carregando = false,
  });

  final String texto;
  final VoidCallback? aoPressionar;
  final bool carregando;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: carregando ? null : aoPressionar,
      child: carregando
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(texto),
    );
  }
}
