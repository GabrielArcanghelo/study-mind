import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/utils/datas.dart';
import '../data/chat_repository.dart';
import '../data/models/conversa.dart';
import '../data/models/mensagem_chat.dart';
import '../data/models/resposta_mensagem.dart';

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(ref.watch(apiClientProvider)),
);

/// Relógio do chat. Existe como provider só para os testes poderem fixar
/// "agora" (o bloqueio do limite diário dura até o fim do dia do aluno).
final relogioChatProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

// Sem retry automático (ver `materias_provider.dart`).
Duration? _semRetry(int tentativa, Object erro) => null;

/// Tudo o que a tela do chat mostra.
class EstadoChat {
  const EstadoChat({
    this.conversa,
    this.mensagens = const [],
    this.textoEnviando,
    this.erroEnvio,
    this.ultimoTexto,
    this.bloqueadoAte,
    this.avisoLimite,
    this.flashcardsPorMensagem = const {},
  });

  /// `null` até o primeiro envio: a conversa só é criada quando há o que
  /// guardar nela (evita conversas vazias no banco).
  final Conversa? conversa;
  final List<MensagemChat> mensagens;

  /// Texto da mensagem que está esperando a IA (aparece como bolha otimista,
  /// com o indicador "digitando"). `null` quando nada está sendo enviado.
  final String? textoEnviando;

  /// Falha do último envio; a tela mostra a mensagem e "Tentar novamente".
  final Object? erroEnvio;

  /// Texto do último envio, para "Tentar novamente".
  final String? ultimoTexto;

  /// Fim do bloqueio por limite diário (instante UTC do início do próximo
  /// dia do aluno). `null` = sem bloqueio.
  final DateTime? bloqueadoAte;
  final String? avisoLimite;

  /// Flashcards salvos pela IA, por id da mensagem do assistente. Só existe
  /// para respostas recebidas nesta sessão: o histórico não guarda isso.
  final Map<int, int> flashcardsPorMensagem;

  bool get enviando => textoEnviando != null;

  bool limiteAtingido(DateTime agora) =>
      bloqueadoAte != null && agora.toUtc().isBefore(bloqueadoAte!);

  /// [conversa], [mensagens], [bloqueadoAte], [avisoLimite] e
  /// [flashcardsPorMensagem] mantêm o valor atual quando omitidos.
  /// [textoEnviando], [erroEnvio] e [ultimoTexto] são sempre substituídos:
  /// cada passo do envio decide o que fica.
  EstadoChat copiarCom({
    Conversa? conversa,
    List<MensagemChat>? mensagens,
    String? textoEnviando,
    Object? erroEnvio,
    String? ultimoTexto,
    DateTime? bloqueadoAte,
    String? avisoLimite,
    Map<int, int>? flashcardsPorMensagem,
  }) {
    return EstadoChat(
      conversa: conversa ?? this.conversa,
      mensagens: mensagens ?? this.mensagens,
      textoEnviando: textoEnviando,
      erroEnvio: erroEnvio,
      ultimoTexto: ultimoTexto,
      bloqueadoAte: bloqueadoAte ?? this.bloqueadoAte,
      avisoLimite: avisoLimite ?? this.avisoLimite,
      flashcardsPorMensagem:
          flashcardsPorMensagem ?? this.flashcardsPorMensagem,
    );
  }
}

/// Estado do chat: abre a conversa mais recente do aluno com o histórico
/// carregado do back-end.
final chatProvider =
    AsyncNotifierProvider.autoDispose<ChatController, EstadoChat>(
      ChatController.new,
      retry: _semRetry,
    );

class ChatController extends AsyncNotifier<EstadoChat> {
  /// Ids locais (negativos) das mensagens do aluno, que o back-end não
  /// devolve no POST. Nunca colidem com os ids reais.
  int _proximoIdLocal = -1;

  @override
  Future<EstadoChat> build() async {
    final repositorio = ref.watch(chatRepositoryProvider);
    final conversas = await repositorio.listarConversas();
    if (conversas.isEmpty) return const EstadoChat();

    final historico = await repositorio.buscarConversa(conversas.first.id);
    return EstadoChat(
      conversa: historico.conversa,
      mensagens: historico.mensagens,
    );
  }

  /// Envia [texto] e devolve `true` se a IA respondeu. Em caso de falha
  /// devolve `false` e a tela devolve o texto ao campo (nada se perde).
  Future<bool> enviar(String texto) async {
    final atual = state.value;
    final conteudo = texto.trim();
    if (atual == null || atual.enviando || conteudo.isEmpty) return false;
    if (conteudo.length > ChatRepository.tamanhoMaximoMensagem) return false;
    if (atual.limiteAtingido(ref.read(relogioChatProvider)())) return false;

    state = AsyncData(
      atual.copiarCom(textoEnviando: conteudo, ultimoTexto: conteudo),
    );

    final repositorio = ref.read(chatRepositoryProvider);
    var conversa = atual.conversa;
    try {
      conversa ??= await repositorio.criarConversa();
      final resposta = await repositorio.enviarMensagem(
        conversaId: conversa.id,
        conteudo: conteudo,
      );
      if (!ref.mounted) return true;
      state = AsyncData(_aposSucesso(atual, conversa, conteudo, resposta));
      return true;
    } on Object catch (erro) {
      if (!ref.mounted) return false;
      // Se a conversa acabou de ser criada, ela é mantida: um novo envio
      // reaproveita a mesma, sem criar outra.
      return _aposFalha(atual.copiarCom(conversa: conversa), conteudo, erro);
    }
  }

  /// Começa uma conversa nova. Com [idAssunto], ela é criada já ligada ao
  /// assunto (os questionários gerados ficam salvos nele). Sem assunto, só
  /// limpa a tela: a conversa é criada no primeiro envio.
  ///
  /// Devolve o erro, ou `null` se deu certo.
  Future<Object?> novaConversa({int? idAssunto}) async {
    final atual = state.value;
    if (atual == null || atual.enviando) return null;

    Conversa? conversa;
    if (idAssunto != null) {
      try {
        conversa = await ref
            .read(chatRepositoryProvider)
            .criarConversa(idAssunto: idAssunto);
      } on Object catch (erro) {
        return erro;
      }
      if (!ref.mounted) return null;
    }

    // O limite é do dia, não da conversa: o bloqueio acompanha o aluno.
    state = AsyncData(
      EstadoChat(
        conversa: conversa,
        bloqueadoAte: atual.bloqueadoAte,
        avisoLimite: atual.avisoLimite,
      ),
    );
    return null;
  }

  EstadoChat _aposSucesso(
    EstadoChat atual,
    Conversa conversa,
    String conteudo,
    RespostaMensagem resposta,
  ) {
    final pergunta = MensagemChat(
      id: _proximoIdLocal--,
      papel: PapelMensagem.usuario,
      conteudo: conteudo,
      criadoEm: DateTime.now().toUtc(),
    );
    final proximo = atual.copiarCom(
      conversa: conversa,
      mensagens: [...atual.mensagens, pergunta, resposta.mensagem],
      flashcardsPorMensagem: {
        ...atual.flashcardsPorMensagem,
        if (resposta.flashcardsCriados > 0)
          resposta.mensagem.id: resposta.flashcardsCriados,
      },
    );
    if (!resposta.atingiuLimite) return proximo;

    // Foi a última mensagem do dia: avisa já, em vez de esperar o 429.
    return proximo.copiarCom(
      bloqueadoAte: _fimDoDia(),
      avisoLimite:
          'Você atingiu o limite de ${resposta.limiteDiario} '
          'usos da IA por dia. Volte amanhã!',
    );
  }

  Future<bool> _aposFalha(EstadoChat base, String conteudo, Object erro) async {
    if (erro is ApiException && erro.limiteDiarioAtingido) {
      // O 429 não é falha genérica: avisa e bloqueia até o fim do dia.
      state = AsyncData(
        base.copiarCom(bloqueadoAte: _fimDoDia(), avisoLimite: erro.mensagem),
      );
      return false;
    }

    if (erro is ApiException && erro.semConexao) {
      // Sem resposta (ex.: tempo esgotado): o back-end pode ter terminado e
      // gravado a conversa mesmo assim. Confere antes de pedir para reenviar,
      // para não duplicar a pergunta.
      final recuperado = await _recuperarHistorico(base);
      if (!ref.mounted) return false;
      if (recuperado != null) {
        state = AsyncData(recuperado);
        return true;
      }
    }

    state = AsyncData(base.copiarCom(erroEnvio: erro, ultimoTexto: conteudo));
    return false;
  }

  /// Recarrega o histórico e devolve o estado novo se a mensagem foi gravada
  /// (surgiram a pergunta e a resposta). `null` se não foi, ou se falhou.
  Future<EstadoChat?> _recuperarHistorico(EstadoChat base) async {
    final conversa = base.conversa;
    if (conversa == null) return null;
    try {
      final historico = await ref
          .read(chatRepositoryProvider)
          .buscarConversa(conversa.id);
      if (historico.mensagens.length < base.mensagens.length + 2) return null;
      return base.copiarCom(
        conversa: historico.conversa,
        mensagens: historico.mensagens,
      );
    } on Object {
      return null;
    }
  }

  /// Início do próximo dia do aluno (UTC-3 fixo), em UTC.
  DateTime _fimDoDia() {
    final agora = ref.read(relogioChatProvider)();
    return DataCalendario.hojeDoAluno(agora).somarDias(1).inicioNoAluno();
  }
}
