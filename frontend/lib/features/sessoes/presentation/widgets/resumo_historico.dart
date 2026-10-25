import 'package:flutter/material.dart';

import '../../data/regras_sessao.dart';

/// Resumo do topo do histórico: quantas sessões atendem ao filtro e o tempo
/// estudado nelas (só as concluídas). Os dois números vêm do servidor e
/// cobrem todas as páginas, não só as já carregadas.
class ResumoHistorico extends StatelessWidget {
  const ResumoHistorico({
    super.key,
    required this.total,
    required this.tempoEstudado,
  });

  final int total;
  final Duration tempoEstudado;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    Widget numero(String valor, String legenda) => Expanded(
      child: Column(
        children: [
          Text(valor, style: tema.textTheme.titleLarge),
          const SizedBox(height: 2),
          Text(
            legenda,
            style: tema.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          children: [
            numero('$total', total == 1 ? 'sessão' : 'sessões'),
            numero(
              tempoEstudado == Duration.zero
                  ? '0 min'
                  : formatarDuracao(tempoEstudado),
              'estudados (só concluídas)',
            ),
          ],
        ),
      ),
    );
  }
}
