// Monta respostas de `GET /desempenho` no formato do back-end, para os testes.

Map<String, dynamic> faixaJson(
  String codigo, {
  int total = 0,
  int acertos = 0,
  double? taxa,
}) => {
  'faixa': codigo,
  'segundos_min': 0,
  'segundos_max': 10,
  'total': total,
  'acertos': acertos,
  'taxa_acerto': taxa,
  'poucos_dados': taxa == null,
};

Map<String, dynamic> semanaJson(
  String inicio, {
  int total = 0,
  double? taxa,
  num? mediana,
}) => {
  'inicio': inicio,
  'total': total,
  'acertos': 0,
  'taxa_acerto': taxa,
  'mediana_segundos': mediana,
  'poucos_dados': taxa == null,
};

/// Faixas e semanas omitidas vêm zeradas ("poucos dados").
Map<String, dynamic> desempenhoJson({
  Map<String, double?> taxasPorFaixa = const {},
  List<(double?, num?)> semanas = const [],
  int total = 0,
  int excluidas = 0,
  double? taxaGeral,
  num? medianaGeral,
}) {
  const inicios = ['2026-10-05', '2026-10-12', '2026-10-19', '2026-10-26'];
  return {
    'filtros': {'semanas': 4, 'materia': null, 'tipo': null, 'dificuldade': null},
    'periodo': {'inicio': '2026-10-05', 'fim': '2026-10-28'},
    'minimo_respostas': 5,
    'total_respostas': total,
    'excluidas_sem_tempo': excluidas,
    'geral': {
      'total': total,
      'acertos': 0,
      'taxa_acerto': taxaGeral,
      'mediana_segundos': medianaGeral,
      'poucos_dados': taxaGeral == null,
    },
    'faixas': [
      for (final codigo in ['ate_10', '10_a_30', '30_a_60', 'mais_de_60'])
        faixaJson(
          codigo,
          total: taxasPorFaixa[codigo] == null ? 2 : 10,
          taxa: taxasPorFaixa[codigo],
        ),
    ],
    'semanas': [
      for (final (indice, inicio) in inicios.indexed)
        semanaJson(
          inicio,
          taxa: indice < semanas.length ? semanas[indice].$1 : null,
          mediana: indice < semanas.length ? semanas[indice].$2 : null,
        ),
    ],
  };
}
