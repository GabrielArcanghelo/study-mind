import '../../../../core/utils/datas.dart';

/// Sequência de dias estudando (objeto `sequencia` de `GET /dashboard`).
///
/// O back-end já entrega a sequência "de hoje": se o aluno passou mais de um
/// dia sem estudar, [atual] vem zerada.
class Sequencia {
  const Sequencia({
    required this.atual,
    required this.maior,
    required this.estudouHoje,
    required this.emRisco,
    this.ultimoDiaEstudado,
  });

  factory Sequencia.fromJson(Map<String, dynamic> json) {
    final ultimoDia = json['ultimo_dia_estudado'] as String?;
    return Sequencia(
      atual: json['sequencia_atual'] as int,
      maior: json['maior_sequencia'] as int,
      estudouHoje: json['estudou_hoje'] as bool,
      emRisco: json['em_risco'] as bool,
      ultimoDiaEstudado: ultimoDia == null
          ? null
          : DataCalendario.daApi(ultimoDia),
    );
  }

  final int atual;
  final int maior;
  final bool estudouHoje;

  /// Tem sequência ativa, mas ainda não estudou hoje.
  final bool emRisco;

  /// Dia do aluno (sem hora); `null` se nunca estudou.
  final DataCalendario? ultimoDiaEstudado;

  Map<String, dynamic> toJson() => {
    'sequencia_atual': atual,
    'maior_sequencia': maior,
    'ultimo_dia_estudado': ultimoDiaEstudado?.paraApi(),
    'estudou_hoje': estudouHoje,
    'em_risco': emRisco,
  };
}
