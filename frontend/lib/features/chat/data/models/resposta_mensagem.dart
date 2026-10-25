import 'mensagem_chat.dart';

/// Resposta de `POST /chat/conversas/<id>/mensagens`:
/// `{"mensagem", "id_questionario", "flashcards_criados", "uso"}`.
class RespostaMensagem {
  const RespostaMensagem({
    required this.mensagem,
    required this.flashcardsCriados,
    required this.mensagensHoje,
    required this.limiteDiario,
    this.idQuestionario,
  });

  factory RespostaMensagem.fromJson(Map<String, dynamic> json) {
    final uso = json['uso'] as Map<String, dynamic>;
    return RespostaMensagem(
      mensagem: MensagemChat.fromJson(json['mensagem'] as Map<String, dynamic>),
      idQuestionario: json['id_questionario'] as int?,
      flashcardsCriados: json['flashcards_criados'] as int? ?? 0,
      mensagensHoje: uso['mensagens_hoje'] as int,
      limiteDiario: uso['limite_diario'] as int,
    );
  }

  /// Resposta da IA (a pergunta do aluno não volta no corpo).
  final MensagemChat mensagem;
  final int? idQuestionario;

  /// Quantos flashcards a IA salvou nesta resposta. Só existe aqui: o
  /// histórico (`GET`) não guarda essa informação.
  final int flashcardsCriados;

  final int mensagensHoje;
  final int limiteDiario;

  /// Foi a última mensagem permitida hoje.
  bool get atingiuLimite => mensagensHoje >= limiteDiario;
}
