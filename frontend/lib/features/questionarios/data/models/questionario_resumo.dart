import '../../../../core/utils/datas.dart';

/// Item da listagem `GET .../assuntos/<id>/questionarios`.
/// Não traz as questões nem tentativas anteriores.
class QuestionarioResumo {
  const QuestionarioResumo({
    required this.id,
    required this.totalQuestoes,
    this.origem,
    this.criadoEm,
  });

  factory QuestionarioResumo.fromJson(Map<String, dynamic> json) =>
      QuestionarioResumo(
        id: json['id'] as int,
        totalQuestoes: json['total_questoes'] as int,
        origem: json['origem'] as String?,
        criadoEm: Datas.lerDaApi(json['criado_em']),
      );

  final int id;
  final int totalQuestoes;

  /// Hoje sempre `"ia"`: o back-end não tem criação manual de questionários.
  final String? origem;

  /// Instante em UTC (exibido em UTC-3 por [Datas]).
  final DateTime? criadoEm;

  Map<String, dynamic> toJson() => {
    'id': id,
    'origem': origem,
    'criado_em': criadoEm?.toUtc().toIso8601String(),
    'total_questoes': totalQuestoes,
  };
}
