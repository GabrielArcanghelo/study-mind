import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../data/chat_repository.dart';

/// Campo de texto + botão de envio (violeta, cor da IA), fixo no rodapé.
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
    final c = context.coresSM;
    final raio = BorderRadius.circular(22);
    OutlineInputBorder borda(Color cor, double largura) => OutlineInputBorder(
      borderRadius: raio,
      borderSide: BorderSide(color: cor, width: largura),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.superficie,
        border: Border(top: BorderSide(color: c.borda)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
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
                    fillColor: c.fundo,
                    border: borda(c.bordaCampo, 1.5),
                    enabledBorder: borda(c.bordaCampo, 1.5),
                    disabledBorder: borda(c.borda, 1.5),
                    focusedBorder: borda(c.ia, 2),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // O botão só liga quando há texto (e o envio está liberado).
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, valor, _) {
                  final temTexto = valor.text.trim().isNotEmpty;
                  return IconButton.filled(
                    tooltip: 'Enviar',
                    style: IconButton.styleFrom(
                      backgroundColor: c.ia,
                      foregroundColor: c.noIa,
                      disabledBackgroundColor: c.trilho,
                      disabledForegroundColor: c.textoSuave,
                      minimumSize: const Size(52, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: habilitado && temTexto ? aoEnviar : null,
                    icon: const Icon(AppIcones.enviar, size: 22),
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
