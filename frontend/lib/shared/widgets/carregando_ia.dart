import 'package:flutter/material.dart';

import '../../core/theme/app_icones.dart';
import '../../core/theme/app_medidas.dart';
import '../../core/theme/cores_study_mind.dart';

/// Mostra um diálogo de carregamento enquanto [acao] roda e o fecha no fim.
///
/// O diálogo não pode ser fechado pelo aluno (nem tocando fora, nem pelo
/// botão voltar): a geração com IA leva até um minuto, e sair no meio não
/// cancelaria a requisição no servidor.
///
/// [titulo] e [mensagem] trocam os textos padrão (ex.: "Lendo seu PDF…").
Future<T> executarComCarregandoIa<T>(
  BuildContext context,
  Future<T> Function() acao, {
  String titulo = 'Gerando com IA…',
  String mensagem = 'Isso pode levar até um minuto. Não feche esta tela.',
}) async {
  // Guardamos a rota do diálogo para removê-la exatamente, mesmo que a ação
  // termine antes de o diálogo ser desenhado (erro imediato de conexão).
  final navegador = Navigator.of(context, rootNavigator: true);
  final rota = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _DialogoCarregandoIa(titulo: titulo, mensagem: mensagem),
  );
  navegador.push(rota);
  try {
    return await acao();
  } finally {
    if (rota.isActive) navegador.removeRoute(rota);
  }
}

class _DialogoCarregandoIa extends StatelessWidget {
  const _DialogoCarregandoIa({required this.titulo, required this.mensagem});

  final String titulo;
  final String mensagem;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    return PopScope(
      canPop: false,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _SeloIa(),
                const SizedBox(height: 20),
                Text(
                  titulo,
                  style: tema.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  mensagem,
                  textAlign: TextAlign.center,
                  style: tema.textTheme.bodyMedium?.copyWith(color: c.texto2),
                ),
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    minHeight: 6,
                    color: c.ia,
                    backgroundColor: c.iaSuave,
                  ),
                ),
                const SizedBox(height: 20),
                for (final opacidade in const [1.0, 0.7, 0.4]) ...[
                  _Esqueleto(opacidade: opacidade),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ícone de brilho num quadrado violeta, com um halo no tom suave.
class _SeloIa extends StatelessWidget {
  const _SeloIa();

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    return Container(
      width: 88,
      height: 88,
      decoration: BoxDecoration(
        color: c.iaSuave,
        borderRadius: BorderRadius.circular(30),
      ),
      alignment: Alignment.center,
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: c.ia,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(AppIcones.ia, color: c.noIa, size: 28),
      ),
    );
  }
}

/// "Esqueleto" de um item sendo gerado (duas linhas cinza).
class _Esqueleto extends StatelessWidget {
  const _Esqueleto({required this.opacidade});

  final double opacidade;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    Widget linha(double fator) => FractionallySizedBox(
      widthFactor: fator,
      alignment: Alignment.centerLeft,
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: c.borda,
          borderRadius: BorderRadius.circular(5),
        ),
      ),
    );
    return Opacity(
      opacity: opacidade,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: c.fundo,
          borderRadius: BorderRadius.circular(AppRaios.campo + 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [linha(0.75), const SizedBox(height: 6), linha(0.5)],
        ),
      ),
    );
  }
}
