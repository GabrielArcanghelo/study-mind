import '../../../../core/utils/datas.dart';

/// Faixas de tempo de resposta, na ordem do gráfico (mesmos códigos do
/// back-end). Os limites ficam na faixa de baixo: 10 s é "até 10 s".
enum FaixaTempo {
  ate10('ate_10', 'Até 10 s'),
  de10a30('10_a_30', '10 a 30 s'),
  de30a60('30_a_60', '30 a 60 s'),
  maisDe60('mais_de_60', 'Mais de 60 s');

  const FaixaTempo(this.codigo, this.rotulo);

  final String codigo;
  final String rotulo;

  static FaixaTempo? daApi(Object? codigo) =>
      values.where((faixa) => faixa.codigo == codigo).firstOrNull;
}

/// Acerto de um grupo de respostas (uma faixa, uma semana ou o geral).
///
/// Com menos respostas que o mínimo do back-end, [poucosDados] é `true` e
/// [taxaAcerto] vem `null`: um "100%" de 2 respostas enganaria o aluno.
class ResumoAcerto {
  const ResumoAcerto({
    required this.total,
    required this.acertos,
    required this.taxaAcerto,
    required this.poucosDados,
  });

  factory ResumoAcerto.fromJson(Map<String, dynamic> json) => ResumoAcerto(
    total: json['total'] as int,
    acertos: json['acertos'] as int,
    taxaAcerto: (json['taxa_acerto'] as num?)?.toDouble(),
    poucosDados: json['poucos_dados'] as bool,
  );

  final int total;
  final int acertos;

  /// Percentual de 0 a 100; `null` com poucos dados.
  final double? taxaAcerto;
  final bool poucosDados;

  Map<String, dynamic> toJson() => {
    'total': total,
    'acertos': acertos,
    'taxa_acerto': taxaAcerto,
    'poucos_dados': poucosDados,
  };
}

/// Uma barra do gráfico: a taxa de acerto numa faixa de tempo.
class DesempenhoFaixa {
  const DesempenhoFaixa({required this.faixa, required this.resumo});

  factory DesempenhoFaixa.fromJson(Map<String, dynamic> json) =>
      DesempenhoFaixa(
        faixa: FaixaTempo.daApi(json['faixa'])!,
        resumo: ResumoAcerto.fromJson(json),
      );

  final FaixaTempo faixa;
  final ResumoAcerto resumo;
}

/// Um ponto das linhas semanais: semana de segunda a domingo (UTC-3).
class DesempenhoSemana {
  const DesempenhoSemana({
    required this.inicio,
    required this.resumo,
    required this.medianaSegundos,
  });

  factory DesempenhoSemana.fromJson(Map<String, dynamic> json) =>
      DesempenhoSemana(
        inicio: DataCalendario.daApi(json['inicio'] as String),
        resumo: ResumoAcerto.fromJson(json),
        medianaSegundos: (json['mediana_segundos'] as num?)?.toDouble(),
      );

  /// Segunda-feira da semana (dia do aluno).
  final DataCalendario inicio;
  final ResumoAcerto resumo;

  /// Tempo típico (mediana); `null` com poucos dados.
  final double? medianaSegundos;
}

/// Resposta de `GET /desempenho`: tudo já calculado pelo back-end.
class Desempenho {
  const Desempenho({
    required this.inicio,
    required this.fim,
    required this.minimoRespostas,
    required this.totalRespostas,
    required this.excluidasSemTempo,
    required this.geral,
    required this.medianaGeralSegundos,
    required this.faixas,
    required this.semanas,
  });

  factory Desempenho.fromJson(Map<String, dynamic> json) {
    final periodo = json['periodo'] as Map<String, dynamic>;
    final geral = json['geral'] as Map<String, dynamic>;
    return Desempenho(
      inicio: DataCalendario.daApi(periodo['inicio'] as String),
      fim: DataCalendario.daApi(periodo['fim'] as String),
      minimoRespostas: json['minimo_respostas'] as int,
      totalRespostas: json['total_respostas'] as int,
      excluidasSemTempo: json['excluidas_sem_tempo'] as int,
      geral: ResumoAcerto.fromJson(geral),
      medianaGeralSegundos: (geral['mediana_segundos'] as num?)?.toDouble(),
      faixas: [
        for (final item in json['faixas'] as List<dynamic>)
          DesempenhoFaixa.fromJson(item as Map<String, dynamic>),
      ],
      semanas: [
        for (final item in json['semanas'] as List<dynamic>)
          DesempenhoSemana.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  final DataCalendario inicio;
  final DataCalendario fim;

  /// Abaixo disso, uma faixa ou semana aparece como "poucos dados".
  final int minimoRespostas;

  /// Respostas com tempo, as únicas que entram nos gráficos.
  final int totalRespostas;

  /// Respostas antigas sem tempo, deixadas de fora (com os mesmos filtros).
  final int excluidasSemTempo;
  final ResumoAcerto geral;
  final double? medianaGeralSegundos;
  final List<DesempenhoFaixa> faixas;
  final List<DesempenhoSemana> semanas;

  bool get vazio => totalRespostas == 0;
}
