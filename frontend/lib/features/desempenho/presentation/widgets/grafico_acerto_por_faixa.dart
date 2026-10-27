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
/// O desenho não é lido por leitores de tela; o [resumo] é.
class GraficoAcertoPorFaixa extends StatelessWidget {
  const GraficoAcertoPorFaixa({
    super.key,
    required this.faixas,
    required this.resumo,
  });

  final List<DesempenhoFaixa> faixas;
  final String resumo;

  static const _altura = 260.0;
  static const _alturaRotulos = 64.0;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final estiloEixo = tema.textTheme.bodySmall;

    return Semantics(
      label: resumo,
      excludeSemantics: true,
      child: SizedBox(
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
              getDrawingHorizontalLine: (_) =>
                  FlLine(color: c.borda, strokeWidth: 1, dashArray: const [4, 4]),
            ),
            barGroups: [
              for (final (indice, faixa) in faixas.indexed)
                BarChartGroupData(
                  x: indice,
                  barRods: [
                    BarChartRodData(
                      toY: faixa.resumo.taxaAcerto ?? 0,
                      color: c.primaria,
                      width: 28,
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
                  reservedSize: 36,
                  getTitlesWidget: (valor, meta) => SideTitleWidget(
                    meta: meta,
                    child: Text('${valor.toInt()}%', style: estiloEixo),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: _alturaRotulos,
                  getTitlesWidget: (valor, meta) => SideTitleWidget(
                    meta: meta,
                    child: _RotuloDaFaixa(faixa: faixas[valor.toInt()]),
                  ),
                ),
              ),
            ),
            // Os valores já estão escritos embaixo das barras.
            barTouchData: BarTouchData(enabled: false),
          ),
        ),
      ),
    );
  }
}

/// Percentual (ou "poucos dados"), nome da faixa e quantidade de respostas.
class _RotuloDaFaixa extends StatelessWidget {
  const _RotuloDaFaixa({required this.faixa});

  final DesempenhoFaixa faixa;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final taxa = faixa.resumo.taxaAcerto;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          taxa == null ? 'poucos dados' : '${Formatadores.percentual(taxa)}%',
          style: taxa == null
              ? tema.textTheme.bodySmall?.copyWith(color: c.textoSuave)
              : tema.textTheme.titleSmall?.copyWith(color: c.primaria),
        ),
        Text(faixa.faixa.rotulo, style: tema.textTheme.bodySmall),
        Text(
          quantidadeDeRespostas(faixa.resumo.total),
          style: tema.textTheme.bodySmall?.copyWith(color: c.textoSuave),
        ),
      ],
    );
  }
}
