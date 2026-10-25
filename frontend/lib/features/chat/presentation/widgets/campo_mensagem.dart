import 'package:flutter/material.dart';

import '../../data/chat_repository.dart';

/// Campo de texto + botão de envio, fixo no rodapé do chat.
class CampoMensagem extends StatelessWidget {
  const CampoMensagem({
    super.key,
    required this.controller,
    required this.habilitado,
    required this.aoEnviar,
  });

  final TextEditingController controller;

  /// `false` enquanto a IA responde ou quando o limite diário foi atingido.
  final bool habilitado;
  final VoidCallback aoEnviar;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 3,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  enabled: habilitado,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: ChatRepository.tamanhoMaximoMensagem,
                  textCapitalization: TextCapitalization.sentences,
                  keyboardType: TextInputType.multiline,
                  // O contador só aparece perto do limite, para não poluir.
                  buildCounter:
                      (
                        context, {
                        required currentLength,
                        required isFocused,
                        required maxLength,
                      }) => currentLength >= (maxLength ?? 0) - 500
                      ? Text('$currentLength/$maxLength')
                      : null,
                  decoration: InputDecoration(
                    hintText: habilitado
                        ? 'Pergunte algo à IA…'
                        : 'Envio indisponível no momento',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // O botão só liga quando há texto (e o envio está liberado).
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, valor, _) {
                  final temTexto = valor.text.trim().isNotEmpty;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: IconButton.filled(
                      tooltip: 'Enviar',
                      onPressed: habilitado && temTexto ? aoEnviar : null,
                      icon: const Icon(Icons.send),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
