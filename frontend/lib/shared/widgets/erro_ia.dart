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

/// Cota diária de uso da IA esgotada (429). Tentar de novo não adianta até o
/// dia seguinte, então só "Entendi". O texto vem do back-end ("Você atingiu o
/// limite de N usos da IA por dia. Volte amanhã!").
Future<void> avisarLimiteDiario(BuildContext context, ApiException erro) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const IconeEmQuadrado(
        icone: AppIcones.bloqueado,
        tom: TomFuncao.chama,
        tamanho: 52,
      ),
      title: const Text('Limite diário atingido'),
      content: Text(erro.mensagem),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(96, 48)),
          onPressed: () => Navigator.pop(context),
          child: const Text('Entendi'),
        ),
      ],
    ),
  );
}
