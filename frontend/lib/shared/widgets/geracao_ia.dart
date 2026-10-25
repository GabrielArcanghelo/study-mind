import 'package:flutter/material.dart';

import 'carregando_ia.dart';
import 'erro_ia.dart';

/// Fluxo completo de uma geração com IA, usado por flashcards e questionários:
/// diálogo de carregamento → em caso de erro, diálogo com "Tentar novamente"
/// → repete enquanto o aluno quiser.
///
/// [gerar] devolve o resultado, ou `null` quando falhou; nesse caso
/// [erroAtual] informa o erro guardado no controller. Devolve o resultado,
/// ou `null` se o aluno desistiu.
Future<T?> gerarComIa<T extends Object>(
  BuildContext context, {
  required Future<T?> Function() gerar,
  required Object? Function() erroAtual,
}) async {
  while (true) {
    if (!context.mounted) return null;
    final resultado = await executarComCarregandoIa(context, gerar);
    if (resultado != null) return resultado;
    if (!context.mounted) return null;

    final tentar = await perguntarTentarNovamente(
      context,
      erroAtual() ?? StateError('Geração interrompida'),
    );
    if (!tentar) return null;
  }
}
