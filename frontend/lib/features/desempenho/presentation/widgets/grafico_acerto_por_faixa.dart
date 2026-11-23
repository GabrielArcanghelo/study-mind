import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/utils/formatadores.dart';
import '../../data/models/desempenho.dart';
import '../leitura_desempenho.dart';

/// Barras **verticais** com a taxa de acerto (0 a 100%) em cada faixa de
/// tempo. Embaixo de cada barra: o percentual, a faixa e quantas respostas
/// ela tem. Faixa com poucos dados fica só com o trilho e o aviso, sem
/// barra: um percentual de 2 respostas enganaria.
///
/// Em telas estreitas (celular), a largura de cada rótulo e da barra se
/// adapta ao espaço de cada coluna para evitar sobreposição horizontal entre
/// textos vizinhos ("poucos dados", "Mais de 60 s", "12 respostas").
///
/// O desenho não é lido por leitores de tela; o [resumo] é.
class GraficoAcertoPorFaixa extends StatelessWidget {
  const GraficoAcertoPorFaixa({
    super.key,
    required this.faixas,
    required this.resumo,
  });

  final List<DesempenhoFaixa> faixas;
  final String resumo;

  static const _altura = 264.0;
  static const _alturaRotulos = 68.0;
  static const _larguraEixoY = 42.0;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final estiloEixo = tema.textTheme.bodySmall;

    return Semantics(
      label: resumo,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, restricoes) {
          final quantidade = faixas.isEmpty ? 1 : faixas.length;
          final larguraUtil = (restricoes.maxWidth - _larguraEixoY).clamp(
            120.0,
            double.infinity,
          );
          final larguraColuna = larguraUtil / quantidade;
          final compacto = larguraColuna < 76;
          final larguraBarra = compacto ? 22.0 : 28.0;
          final larguraRotulo = (larguraColuna - 6).clamp(40.0, 140.0);

          return SizedBox(
            height: _altura,
            child: BarChart(
              BarChartData(
                minY: 0,
                maxY: 100,
                alignment: BarChartAlignment.spaceAround,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: c.borda,
                    strokeWidth: 1,
                    dashArray: const [4, 4],
                  ),
                ),
                barGroups: [
                  for (final (indice, faixa) in faixas.indexed)
                    BarChartGroupData(
                      x: indice,
                      barRods: [
                        BarChartRodData(
                          toY: faixa.resumo.taxaAcerto ?? 0,
                          color: c.primaria,
                          width: larguraBarra,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: 100,
                            color: c.trilho,
                          ),
                        ),
                      ],
                    ),
                ],
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 25,
                      reservedSize: _larguraEixoY,
                      getTitlesWidget: (valor, meta) => SideTitleWidget(
                        meta: meta,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('${valor.toInt()}%', style: estiloEixo),
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: _alturaRotulos,
                      getTitlesWidget: (valor, meta) => SideTitleWidget(
                        meta: meta,
                        child: _RotuloDaFaixa(
                          faixa: faixas[valor.toInt()],
                          larguraMaxima: larguraRotulo,
                        ),
                      ),
                    ),
                  ),
                ),
                // Os valores já estão escritos embaixo das barras.
                barTouchData: BarTouchData(enabled: false),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Percentual (ou "poucos dados"), nome da faixa e quantidade de respostas.
///
/// Limitado a [larguraMaxima] com [FittedBox] em cada linha para que, em telas
/// estreitas de celular, nenhuma coluna invada a coluna vizinha nem quebre em
/// várias linhas.
class _RotuloDaFaixa extends StatelessWidget {
  const _RotuloDaFaixa({
    required this.faixa,
    required this.larguraMaxima,
  });

  final DesempenhoFaixa faixa;
  final double larguraMaxima;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final taxa = faixa.resumo.taxaAcerto;
    return SizedBox(
      width: larguraMaxima,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              taxa == null
                  ? 'poucos dados'
                  : '${Formatadores.percentual(taxa)}%',
              maxLines: 1,
              style: taxa == null
                  ? tema.textTheme.bodySmall?.copyWith(color: c.textoSuave)
                  : tema.textTheme.titleSmall?.copyWith(color: c.primaria),
            ),
          ),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              faixa.faixa.rotulo,
              maxLines: 1,
              style: tema.textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              quantidadeDeRespostas(faixa.resumo.total),
              maxLines: 1,
              style: tema.textTheme.bodySmall?.copyWith(color: c.textoSuave),
            ),
          ),
        ],
      ),
    );
  }
}
