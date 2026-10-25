import '../../../../core/utils/datas.dart';

enum PapelMensagem {
  usuario,
  assistente;

  static PapelMensagem daApi(String valor) => switch (valor) {
    'usuario' => PapelMensagem.usuario,
    'assistente' => PapelMensagem.assistente,
    _ => throw FormatException('Papel de mensagem desconhecido', valor),
  };
}

/// Mensagem do chat, como vem em `GET /chat/conversas/<id>` e em
/// `POST /chat/conversas/<id>/mensagens`:
/// `{"id", "papel", "conteudo", "intencao", "id_questionario_gerado", "criado_em"}`.
class MensagemChat {
  const MensagemChat({
    required this.id,
    required this.papel,
    required this.conteudo,
    required this.criadoEm,
    this.intencao,
    this.idQuestionarioGerado,
  });

  factory MensagemChat.fromJson(Map<String, dynamic> json) => MensagemChat(
    id: json['id'] as int,
    papel: PapelMensagem.daApi(json['papel'] as String),
    conteudo: json['conteudo'] as String,
    intencao: json['intencao'] as String?,
    idQuestionarioGerado: json['id_questionario_gerado'] as int?,
    criadoEm: Datas.lerDaApi(json['criado_em']) ?? DateTime.now().toUtc(),
  );

  final int id;
  final PapelMensagem papel;
  final String conteudo;

  /// `conversa`, `gerar_questionario`, `gerar_flashcards`, `dica_estudo`...
  final String? intencao;

  /// Só vem preenchido quando a conversa está ligada a um assunto: sem
  /// assunto o back-end não salva o questionário.
  final int? idQuestionarioGerado;

  final DateTime criadoEm;

  bool get doAssistente => papel == PapelMensagem.assistente;
}
