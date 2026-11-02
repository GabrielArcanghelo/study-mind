import 'package:flutter/material.dart';

import '../../core/theme/app_icones.dart';
import '../../core/theme/cores_study_mind.dart';
import 'icone_em_quadrado.dart';

/// Pede confirmação antes de uma ação. Devolve `true` somente se o aluno
/// confirmar; fechar o diálogo ou tocar em "Cancelar" devolve `false`.
///
/// Use [destrutiva] para ações irreversíveis (exclusão): aparece o ícone de
/// alerta em coral no topo e o botão de confirmação fica na cor destrutiva.
Future<bool> confirmarAcao(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  required String rotuloConfirmar,
  String rotuloCancelar = 'Cancelar',
  bool destrutiva = false,
}) async {
  final confirmou = await showDialog<bool>(
    context: context,
    builder: (context) {
      final c = context.coresSM;
      return AlertDialog(
        icon: destrutiva
            ? const IconeEmQuadrado(
                icone: AppIcones.alerta,
                tom: TomFuncao.erro,
                tamanho: 52,
              )
            : null,
        title: Text(titulo),
        content: SingleChildScrollView(child: Text(mensagem)),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: c.texto2),
            onPressed: () => Navigator.pop(context, false),
            child: Text(rotuloCancelar),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(96, 48),
              backgroundColor: destrutiva ? c.erroBotao : null,
              foregroundColor: destrutiva ? c.noErroBotao : null,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(rotuloConfirmar),
          ),
        ],
      );
    },
  );
  return confirmou ?? false;
}
