import '../../../../core/utils/datas.dart';

/// Resposta de `POST /flashcards/<id>/revisar`: o novo agendamento SM-2.
class ResultadoRevisao {
  const ResultadoRevisao({
    required this.id,
    required this.repeticoes,
    required this.intervaloDias,
    required this.fatorFacilidade,
    required this.proximaRevisao,
  });

  factory ResultadoRevisao.fromJson(Map<String, dynamic> json) =>
      ResultadoRevisao(
        id: json['id'] as int,
        repeticoes: json['repeticoes'] as int,
        intervaloDias: json['intervalo_dias'] as int,
        // Vem como número JSON (ex.: 2.5 ou 3): pode chegar como int no Dart.
        fatorFacilidade: (json['fator_facilidade'] as num).toDouble(),
        proximaRevisao: DataCalendario.daApi(json['proxima_revisao'] as String),
      );

  final int id;
  final int repeticoes;
  final int intervaloDias;
  final double fatorFacilidade;
  final DataCalendario proximaRevisao;

  Map<String, dynamic> toJson() => {
    'id': id,
    'repeticoes': repeticoes,
    'intervalo_dias': intervaloDias,
    'fator_facilidade': fatorFacilidade,
    'proxima_revisao': proximaRevisao.paraApi(),
  };
}
