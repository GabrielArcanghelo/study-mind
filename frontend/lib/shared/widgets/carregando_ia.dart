import 'package:flutter/material.dart';

/// Mostra um diálogo de carregamento enquanto [acao] roda e o fecha no fim.
///
/// O diálogo não pode ser fechado pelo aluno (nem tocando fora, nem pelo
/// botão voltar): a geração com IA leva até um minuto, e sair no meio não
/// cancelaria a requisição no servidor.
Future<T> executarComCarregandoIa<T>(
  BuildContext context,
  Future<T> Function() acao,
) async {
  // Guardamos a rota do diálogo para removê-la exatamente, mesmo que a ação
  // termine antes de o diálogo ser desenhado (erro imediato de conexão).
  final navegador = Navigator.of(context, rootNavigator: true);
  final rota = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _DialogoCarregandoIa(),
  );
  navegador.push(rota);
  try {
    return await acao();
  } finally {
    if (rota.isActive) navegador.removeRoute(rota);
  }
}

class _DialogoCarregandoIa extends StatelessWidget {
  const _DialogoCarregandoIa();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return PopScope(
      canPop: false,
      child: AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            const CircularProgressIndicator(),
            const SizedBox(height: 24),
            Text(
              'Gerando com IA…',
              style: tema.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Isso pode levar até um minuto. Não feche esta tela.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
