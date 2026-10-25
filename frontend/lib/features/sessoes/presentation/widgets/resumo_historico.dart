import 'package:flutter/material.dart';

import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../data/regras_sessao.dart';

/// Resumo do topo do histórico, em dois cartões: quantas sessões atendem ao
/// filtro e o tempo estudado nelas (só as concluídas, em verde). Os dois
/// números vêm do servidor e cobrem todas as páginas, não só as carregadas.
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
    final c = context.coresSM;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Cartao(
              valor: '$total',
              legenda: total == 1 ? 'sessão' : 'sessões',
              fundo: c.superficie,
              borda: c.borda,
              corValor: c.tinta,
              corLegenda: c.textoSuave,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _Cartao(
              valor: tempoEstudado == Duration.zero
                  ? '0 min'
                  : formatarDuracao(tempoEstudado),
              legenda: 'estudados (só concluídas)',
              fundo: c.sucessoSuave,
              borda: c.sucessoSuave,
              corValor: c.sucessoForte,
              corLegenda: c.sucessoForte,
            ),
          ),
        ],
      ),
    );
  }
}

class _Cartao extends StatelessWidget {
  const _Cartao({
    required this.valor,
    required this.legenda,
    required this.fundo,
    required this.borda,
    required this.corValor,
    required this.corLegenda,
  });

  final String valor;
  final String legenda;
  final Color fundo;
  final Color borda;
  final Color corValor;
  final Color corLegenda;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(AppRaios.destaque),
        border: Border.all(color: borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            valor,
            style: TextStyle(
              fontFamily: AppFontes.titulos,
              fontWeight: FontWeight.w800,
              fontSize: 24,
              color: corValor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            legenda,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: corLegenda,
            ),
          ),
        ],
      ),
    );
  }
}
