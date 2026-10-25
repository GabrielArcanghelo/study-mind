/// Correção devolvida por `POST /questionarios/<id>/responder`.
///
/// Não existe rota para consultar tentativas depois: este objeto só existe
/// na tela, logo após responder (sem histórico no MVP).
class ResultadoQuestionario {
  const ResultadoQuestionario({
    required this.idTentativa,
    required this.pontuacao,
    required this.acertos,
    required this.totalQuestoes,
    required this.detalhes,
  });

  factory ResultadoQuestionario.fromJson(Map<String, dynamic> json) =>
      ResultadoQuestionario(
        idTentativa: json['id_tentativa'] as int,
        // Percentual de 0 a 100; pode chegar como int (ex.: 100) ou double.
        pontuacao: (json['pontuacao'] as num).toDouble(),
        acertos: json['acertos'] as int,
        totalQuestoes: json['total_questoes'] as int,
        detalhes: (json['detalhes'] as List<dynamic>)
            .map(
              (item) => DetalheCorrecao.fromJson(item as Map<String, dynamic>),
            )
            .toList(),
      );

  final int idTentativa;
  final double pontuacao;
  final int acertos;
  final int totalQuestoes;

  /// Uma entrada por questão **enviada**.
  final List<DetalheCorrecao> detalhes;

  DetalheCorrecao? detalheDa(int idQuestao) =>
      detalhes.where((detalhe) => detalhe.idQuestao == idQuestao).firstOrNull;

  Map<String, dynamic> toJson() => {
    'id_tentativa': idTentativa,
    'pontuacao': pontuacao,
    'acertos': acertos,
    'total_questoes': totalQuestoes,
    'detalhes': detalhes.map((detalhe) => detalhe.toJson()).toList(),
  };
}

class DetalheCorrecao {
  const DetalheCorrecao({
    required this.idQuestao,
    required this.correta,
    required this.alternativaCorreta,
    this.explicacao,
  });

  factory DetalheCorrecao.fromJson(Map<String, dynamic> json) =>
      DetalheCorrecao(
        idQuestao: json['id_questao'] as int,
        correta: json['correta'] as bool,
        alternativaCorreta: json['alternativa_correta'] as String,
        explicacao: json['explicacao'] as String?,
      );

  final int idQuestao;
  final bool correta;
  final String alternativaCorreta;
  final String? explicacao;

  Map<String, dynamic> toJson() => {
    'id_questao': idQuestao,
    'correta': correta,
    'alternativa_correta': alternativaCorreta,
    'explicacao': explicacao,
  };
}
