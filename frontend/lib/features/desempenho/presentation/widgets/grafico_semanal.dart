import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/utils/datas.dart';

/// Um ponto da linha: a semana e o valor (`null` = poucos dados).
typedef PontoSemanal = ({DataCalendario semana, double? valor});

/// Linha semanal de **uma** medida (taxa de acerto ou tempo típico).
///
/// São dois gráficos separados em vez de um com dois eixos: misturar
/// percentual e segundos na mesma área confunde a leitura. Semanas com
/// poucos dados não têm ponto e quebram a linha (`FlSpot.nullSpot`).
///
/// O passo dos rótulos de data no eixo horizontal é calculado de trás para
/// frente a partir da última semana (`(ultimo - indice) % passo == 0`) e
/// ajustado à largura disponível: assim a semana atual sempre aparece e
/// nunca há duas datas vizinhas encavaladas (como acontecia nos índices 6 e 7
/// no filtro de 8 semanas).
///
/// O desenho não é lido por leitores de tela; o [resumo] é.
class GraficoSemanal extends StatelessWidget {
  const GraficoSemanal({
    super.key,
    required this.pontos,
    required this.maxY,
    required this.intervaloY,
    required this.formatarValor,
    required this.resumo,
  });

  final List<PontoSemanal> pontos;
  final double maxY;
  final double intervaloY;

  /// Texto do eixo e da dica ao tocar (ex.: `75%`, `12 s`).
  final String Function(double valor) formatarValor;
  final String resumo;

  static const _larguraEixoY = 46.0;
  static const _folgaDireita = 16.0;
  static const _larguraMinimaPorRotulo = 54.0;

  /// Passo mínimo entre rótulos do eixo X, considerando a quantidade de
  /// semanas e a largura disponível para a área do gráfico.
  int _calcularPasso(double larguraAreaGrafico) {
    final passoPorQuantidade = switch (pontos.length) {
      <= 4 => 1,
      <= 8 => 2,
      _ => 3,
    };
    final ultimo = pontos.length - 1;
    if (ultimo <= 0) return 1;

    final maxIntervalos = (larguraAreaGrafico / _larguraMinimaPorRotulo)
        .floor()
        .clamp(1, ultimo);
    final passoPorLargura = (ultimo / maxIntervalos).ceil();
    return passoPorQuantidade >= passoPorLargura
        ? passoPorQuantidade
        : passoPorLargura;
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final estiloEixo = tema.textTheme.bodySmall;
    final ultimo = pontos.length - 1;

    return Semantics(
      label: resumo,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, restricoes) {
          final larguraUtil =
              (restricoes.maxWidth - _larguraEixoY - _folgaDireita).clamp(
                80.0,
                double.infinity,
              );
          final passo = _calcularPasso(larguraUtil);

          return SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: ultimo.toDouble(),
                minY: 0,
                maxY: maxY,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: intervaloY,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: c.borda,
                    strokeWidth: 1,
                    dashArray: const [4, 4],
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (final (indice, ponto) in pontos.indexed)
                        ponto.valor == null
                            ? FlSpot.nullSpot
                            : FlSpot(indice.toDouble(), ponto.valor!),
                    ],
                    color: c.primaria,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                        radius: 4,
                        color: c.primaria,
                        strokeWidth: 2,
                        strokeColor: c.superficie,
                      ),
                    ),
                  ),
                ],
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  // Reserva uma pequena folga à direita para que a última data
                  // (centralizada em x = ultimo) não fique cortada na borda.
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: _folgaDireita,
                      getTitlesWidget: (_, _) => const SizedBox.shrink(),
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: intervaloY,
                      reservedSize: _larguraEixoY,
                      getTitlesWidget: (valor, meta) => SideTitleWidget(
                        meta: meta,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(formatarValor(valor), style: estiloEixo),
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      reservedSize: 28,
                      getTitlesWidget: (valor, meta) {
                        final indice = valor.toInt();
                        if (indice < 0 || indice > ultimo) {
                          return const SizedBox.shrink();
                        }
                        // Contando de trás para frente a partir de `ultimo`, a
                        // última semana sempre aparece e todas as datas exibidas
                        // mantêm exatamente `passo` semanas de distância entre si.
                        final mostrar =
                            ultimo == 0 || (ultimo - indice) % passo == 0;
                        if (!mostrar) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            pontos[indice].semana.formatarDiaMes(),
                            style: estiloEixo,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipColor: (_) => tema.colorScheme.inverseSurface,
                    tooltipBorderRadius: BorderRadius.circular(10),
                    getTooltipItems: (tocados) => [
                      for (final ponto in tocados)
                        LineTooltipItem(
                          'Semana de '
                          '${pontos[ponto.x.toInt()].semana.formatarDiaMes()}\n'
                          '${formatarValor(ponto.y)}',
                          TextStyle(color: tema.colorScheme.onInverseSurface),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
