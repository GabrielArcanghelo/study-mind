import 'package:flutter/material.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_icones.dart';
import 'icone_em_quadrado.dart';

/// Informa que a geração com IA falhou. Devolve `true` se o aluno tocar em
/// "Tentar novamente".
///
/// No 502 a mensagem é a amigável de [ApiException.mensagemParaIa], nunca o
/// `erro` cru do back-end. A falha da IA não desloga o aluno.
Future<bool> perguntarTentarNovamente(
  BuildContext context,
  Object erro, {
  String titulo = 'Não foi possível gerar',
}) async {
  final tentar = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const IconeEmQuadrado(
        icone: AppIcones.semConexao,
        tom: TomFuncao.ia,
        tamanho: 52,
      ),
      title: Text(titulo),
      content: Text(ApiException.mensagemParaIa(erro)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Fechar'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(96, 48)),
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(AppIcones.atualizar, size: 18),
          label: const Text('Tentar novamente'),
        ),
      ],
    ),
  );
  return tentar ?? false;
}
