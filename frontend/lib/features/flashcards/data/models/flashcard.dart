import '../../../../core/utils/datas.dart';

/// Flashcard de um assunto, como vem em `GET .../flashcards` e
/// `POST .../flashcards/gerar`.
class Flashcard {
  const Flashcard({
    required this.id,
    required this.pergunta,
    required this.resposta,
    required this.proximaRevisao,
    required this.repeticoes,
  });

  /// A resposta de `/gerar` não traz `repeticoes`: o back-end cria todo card
  /// com 0 repetições, então esse é o valor quando o campo falta.
  factory Flashcard.fromJson(Map<String, dynamic> json) => Flashcard(
    id: json['id'] as int,
    pergunta: json['pergunta'] as String,
    resposta: json['resposta'] as String,
    proximaRevisao: DataCalendario.daApi(json['proxima_revisao'] as String),
    repeticoes: json['repeticoes'] as int? ?? 0,
  );

  final int id;
  final String pergunta;
  final String resposta;

  /// Dia (sem hora) em que o card volta para a fila de revisão.
  final DataCalendario proximaRevisao;
  final int repeticoes;

  /// Está na fila de hoje (inclui os atrasados), como em `GET /flashcards/revisao`.
  bool pendenteEm(DataCalendario hoje) => !proximaRevisao.depoisDe(hoje);

  Map<String, dynamic> toJson() => {
    'id': id,
    'pergunta': pergunta,
    'resposta': resposta,
    'proxima_revisao': proximaRevisao.paraApi(),
    'repeticoes': repeticoes,
  };
}
