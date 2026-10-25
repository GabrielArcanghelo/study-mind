import 'package:flutter/material.dart';

import '../../core/api/api_exception.dart';

/// Informa que a geração com IA falhou. Devolve `true` se o aluno tocar em
/// "Tentar novamente".
///
/// No 502 a mensagem é a amigável de [ApiException.mensagemParaIa], nunca o
/// `erro` cru do back-end. A falha da IA não desloga o aluno.
Future<bool> perguntarTentarNovamente(BuildContext context, Object erro) async {
  final tentar = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.cloud_off_outlined),
      title: const Text('Não foi possível gerar'),
      content: Text(ApiException.mensagemParaIa(erro)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Fechar'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 48)),
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(Icons.refresh),
          label: const Text('Tentar novamente'),
        ),
      ],
    ),
  );
  return tentar ?? false;
}
