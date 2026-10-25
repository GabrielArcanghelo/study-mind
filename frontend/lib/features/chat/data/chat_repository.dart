import '../../../core/api/api_client.dart';
import 'models/conversa.dart';
import 'models/mensagem_chat.dart';
import 'models/resposta_mensagem.dart';

/// Uma conversa com seu histórico (`GET /chat/conversas/<id>`).
typedef ConversaComHistorico = ({
  Conversa conversa,
  List<MensagemChat> mensagens,
});

/// Único ponto que chama as rotas `/chat/conversas`.
class ChatRepository {
  ChatRepository(this._api);

  final ApiClient _api;

  /// Limite do back-end para o texto de uma mensagem.
  static const tamanhoMaximoMensagem = 4000;

  /// Conversas do aluno, da mais recente para a mais antiga.
  Future<List<Conversa>> listarConversas() async {
    final dados = await _api.get('/chat/conversas') as List<dynamic>;
    return dados
        .map((item) => Conversa.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Conversa> criarConversa({int? idAssunto}) async {
    final dados = await _api.post(
      '/chat/conversas',
      // `?`: o campo só entra no JSON quando não é nulo.
      dados: {'id_assunto': ?idAssunto},
    ) as Map<String, dynamic>;
    return Conversa.fromJson(dados);
  }

  Future<ConversaComHistorico> buscarConversa(int id) async {
    final dados = await _api.get('/chat/conversas/$id') as Map<String, dynamic>;
    return (
      conversa: Conversa.fromJson(dados),
      mensagens: (dados['mensagens'] as List<dynamic>)
          .map((item) => MensagemChat.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Rota de IA: o back-end pode levar vários segundos (timeout de 120 s).
  /// Erros esperados: 429 (limite diário) e 502 (IA indisponível).
  Future<RespostaMensagem> enviarMensagem({
    required int conversaId,
    required String conteudo,
  }) async {
    final dados = await _api.post(
      '/chat/conversas/$conversaId/mensagens',
      dados: {'conteudo': conteudo},
      rotaDeIa: true,
    ) as Map<String, dynamic>;
    return RespostaMensagem.fromJson(dados);
  }
}
