/// Item da fila do dia (`GET /flashcards/revisao`).
///
/// A fila traz cards de todos os assuntos; [idAssunto] permite filtrar por
/// assunto no app, já que a rota não aceita filtro.
class CartaoRevisao {
  const CartaoRevisao({
    required this.id,
    required this.pergunta,
    required this.resposta,
    required this.idAssunto,
  });

  factory CartaoRevisao.fromJson(Map<String, dynamic> json) => CartaoRevisao(
    id: json['id'] as int,
    pergunta: json['pergunta'] as String,
    resposta: json['resposta'] as String,
    idAssunto: json['id_assunto'] as int,
  );

  final int id;
  final String pergunta;
  final String resposta;
  final int idAssunto;

  Map<String, dynamic> toJson() => {
    'id': id,
    'pergunta': pergunta,
    'resposta': resposta,
    'id_assunto': idAssunto,
  };
}
