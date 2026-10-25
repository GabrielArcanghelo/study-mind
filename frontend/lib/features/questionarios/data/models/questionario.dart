/// Questionário com as questões, como vem de `POST .../questionarios/gerar`
/// e `GET /questionarios/<id>`.
///
/// O gabarito e a explicação nunca vêm aqui: só aparecem na correção
/// (`ResultadoQuestionario`), depois de responder.
class Questionario {
  const Questionario({required this.id, required this.questoes});

  factory Questionario.fromJson(Map<String, dynamic> json) => Questionario(
    id: json['id'] as int,
    questoes: (json['questoes'] as List<dynamic>)
        .map((item) => Questao.fromJson(item as Map<String, dynamic>))
        .toList(),
  );

  final int id;
  final List<Questao> questoes;

  Map<String, dynamic> toJson() => {
    'id': id,
    'questoes': questoes.map((questao) => questao.toJson()).toList(),
  };
}

/// Questão de múltipla escolha. A resposta é enviada como o **texto** da
/// alternativa escolhida (não letra nem índice).
class Questao {
  const Questao({
    required this.id,
    required this.enunciado,
    required this.alternativas,
  });

  factory Questao.fromJson(Map<String, dynamic> json) => Questao(
    id: json['id'] as int,
    enunciado: json['enunciado'] as String,
    alternativas: (json['alternativas'] as List<dynamic>)
        .map((alternativa) => alternativa as String)
        .toList(),
  );

  final int id;
  final String enunciado;
  final List<String> alternativas;

  Map<String, dynamic> toJson() => {
    'id': id,
    'enunciado': enunciado,
    'alternativas': alternativas,
  };
}
