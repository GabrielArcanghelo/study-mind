import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/utils/formatadores.dart';

/// Uma barra do gráfico: rótulo (matéria ou assunto), valor de 0 a 100 e cor.
typedef BarraDominio = ({String rotulo, double valor, Color cor});

/// Gráfico de barras **horizontais** do coeficiente de domínio (0 a 100%).
///
/// Horizontal porque nomes de matéria/assunto costumam ser longos: na
/// lateral eles cabem; embaixo de barras verticais ficariam cortados.
/// As barras seguem a ordem recebida (a primeira fica no topo).
class GraficoDominio extends StatelessWidget {
  const GraficoDominio({super.key, required this.barras, this.aoTocar});

  final List<BarraDominio> barras;

  /// Chamado com o índice da barra tocada (ex.: abrir o detalhamento).
  final ValueChanged<int>? aoTocar;

  static const _alturaPorBarra = 44.0;
  static const _alturaEixo = 32.0;
  static const _larguraRotulos = 120.0;

  String _descricao(BarraDominio barra) =>
      '${barra.rotulo}: ${Formatadores.percentual(barra.valor)}%';

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    final estiloEixo = tema.textTheme.bodySmall;

    return Semantics(
      // O desenho do gráfico não é lido por leitores de tela: o resumo é.
      label: 'Gráfico de domínio. ${barras.map(_descricao).join('; ')}',
      excludeSemantics: true,
      child: SizedBox(
        height: barras.length * _alturaPorBarra + _alturaEixo,
        child: BarChart(
          BarChartData(
            // Gira 90° no sentido horário: as barras crescem para a direita,
            // os nomes (eixo de baixo) vão para a esquerda e a escala de
            // 0 a 100% (eixo da esquerda) vai para o topo. O fl_chart gira os
            // textos de volta, então eles continuam na horizontal.
            rotationQuarterTurns: 1,
            minY: 0,
            maxY: 100,
            alignment: BarChartAlignment.spaceAround,
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: 25,
              getDrawingHorizontalLine: (_) => FlLine(
                color: cores.outlineVariant,
                strokeWidth: 1,
                dashArray: const [4, 4],
              ),
            ),
            barGroups: [
              for (final (indice, barra) in barras.indexed)
                BarChartGroupData(
                  x: indice,
                  barRods: [
                    BarChartRodData(
                      toY: barra.valor,
                      color: barra.cor,
                      width: 14,
                      borderRadius: BorderRadius.circular(7),
                      // Trilho de fundo até 100%, para dar noção do quanto falta.
                      backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: 100,
                        color: cores.surfaceContainerHighest,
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
                  reservedSize: 28,
                  getTitlesWidget: (valor, meta) => SideTitleWidget(
                    meta: meta,
                    child: Text('${valor.toInt()}%', style: estiloEixo),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: _larguraRotulos,
                  getTitlesWidget: (valor, meta) => SideTitleWidget(
                    meta: meta,
                    child: SizedBox(
                      width: _larguraRotulos - 8,
                      child: Text(
                        barras[valor.toInt()].rotulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: estiloEixo,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipColor: (_) => cores.inverseSurface,
                tooltipBorderRadius: BorderRadius.circular(10),
                getTooltipItem: (_, indice, _, _) => BarTooltipItem(
                  _descricao(barras[indice]),
                  TextStyle(color: cores.onInverseSurface),
                ),
              ),
              touchCallback: (evento, resposta) {
                final indice = resposta?.spot?.touchedBarGroupIndex;
                if (evento is FlTapUpEvent && indice != null) {
                  aoTocar?.call(indice);
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}
