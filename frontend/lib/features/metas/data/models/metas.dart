import '../../../../core/utils/datas.dart';

/// Progresso de uma meta (objeto `diaria` ou `semanal` de `GET /dashboard`).
///
/// Sem meta no período, [metaMinutos] e [percentual] vêm `null`, mas
/// [minutosEstudados] continua sendo informado.
class ProgressoMeta {
  const ProgressoMeta({
    required this.minutosEstudados,
    this.metaMinutos,
    this.percentual,
  });

  factory ProgressoMeta.fromJson(Map<String, dynamic> json) => ProgressoMeta(
    metaMinutos: json['meta_minutos'] as int?,
    minutosEstudados: json['minutos_estudados'] as int,
    percentual: (json['percentual'] as num?)?.toDouble(),
  );

  final int? metaMinutos;

  /// Só sessões concluídas, no dia do aluno (UTC-3) em que terminaram.
  final int minutosEstudados;

  /// Sem teto: pode passar de 100 (ex.: 120.0).
  final double? percentual;

  bool get definida => metaMinutos != null;

  bool get cumprida => definida && minutosEstudados >= metaMinutos!;

  /// Minutos que faltam para a meta (0 se já cumprida ou sem meta).
  int get faltam {
    final meta = metaMinutos;
    if (meta == null || minutosEstudados >= meta) return 0;
    return meta - minutosEstudados;
  }

  Map<String, dynamic> toJson() => {
    'meta_minutos': metaMinutos,
    'minutos_estudados': minutosEstudados,
    'percentual': percentual,
  };
}

/// Objeto `metas` de `GET /dashboard` (mesmo formato de `GET /metas`).
class ProgressoMetas {
  const ProgressoMetas({
    required this.diaria,
    required this.semanal,
    required this.inicioSemana,
  });

  factory ProgressoMetas.fromJson(Map<String, dynamic> json) => ProgressoMetas(
    diaria: ProgressoMeta.fromJson(json['diaria'] as Map<String, dynamic>),
    semanal: ProgressoMeta.fromJson(json['semanal'] as Map<String, dynamic>),
    inicioSemana: DataCalendario.daApi(json['inicio_semana'] as String),
  );

  final ProgressoMeta diaria;
  final ProgressoMeta semanal;

  /// Segunda-feira da semana atual, no dia do aluno.
  final DataCalendario inicioSemana;

  /// Domingo da semana atual.
  DataCalendario get fimSemana => inicioSemana.somarDias(6);

  bool get temAlguma => diaria.definida || semanal.definida;

  Map<String, dynamic> toJson() => {
    'diaria': diaria.toJson(),
    'semanal': semanal.toJson(),
    'inicio_semana': inicioSemana.paraApi(),
  };
}
