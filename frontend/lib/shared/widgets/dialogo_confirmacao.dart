import 'package:flutter/material.dart';

/// Pede confirmação antes de uma ação. Devolve `true` somente se o aluno
/// confirmar; fechar o diálogo ou tocar em "Cancelar" devolve `false`.
///
/// Use [destrutiva] para ações irreversíveis (exclusão): o botão de
/// confirmação fica na cor de erro.
Future<bool> confirmarAcao(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  required String rotuloConfirmar,
  bool destrutiva = false,
}) async {
  final confirmou = await showDialog<bool>(
    context: context,
    builder: (context) {
      final cores = Theme.of(context).colorScheme;
      return AlertDialog(
        title: Text(titulo),
        content: SingleChildScrollView(child: Text(mensagem)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(88, 48),
              backgroundColor: destrutiva ? cores.error : null,
              foregroundColor: destrutiva ? cores.onError : null,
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
