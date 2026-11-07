import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_exception.dart';
import 'package:study_mind/features/chat/data/chat_repository.dart';
import 'package:study_mind/features/chat/providers/chat_provider.dart';

import '../../helpers/fakes.dart';

/// 14/10/2026 12:00 no horário do aluno (UTC-3). O dia dele acaba em
/// 15/10 03:00 UTC.
final _agora = DateTime.utc(2026, 10, 14, 15);
final _fimDoDia = DateTime.utc(2026, 10, 15, 3);

Map<String, dynamic> _msg(
  int id,
  String papel,
  String conteudo, {
  int? questionario,
}) => {
  'id': id,
  'papel': papel,
  'conteudo': conteudo,
  'intencao': 'conversa',
  'id_questionario_gerado': questionario,
  'criado_em': '2026-10-14T14:00:00Z',
};

Map<String, dynamic> _conversa(int id, {int? assunto}) => {
  'id': id,
  'titulo': 'Teste',
  'id_assunto': assunto,
  'atualizado_em': '2026-10-14T14:00:00Z',
};

/// "Servidor" do chat. [aoEnviar] decide a resposta do POST de mensagens.
class _Servidor {
  _Servidor({
    this.conversas = const [],
    List<Map<String, dynamic>>? historico,
    required this.aoEnviar,
  }) : historico = historico ?? [];

  final List<Map<String, dynamic>> conversas;
  final List<Map<String, dynamic>> historico;
  final Future<RespostaFalsa> Function(
    RequestOptions opcoes,
    _Servidor servidor,
  )
  aoEnviar;

  Future<RespostaFalsa> responder(RequestOptions opcoes) async {
    final caminho = opcoes.path;
    if (caminho == '/chat/conversas' && opcoes.method == 'GET') {
      return RespostaFalsa(200, conversas);
    }
    if (caminho == '/chat/conversas' && opcoes.method == 'POST') {
      return RespostaFalsa(201, _conversa(99));
    }
    if (caminho.endsWith('/mensagens')) return aoEnviar(opcoes, this);
    // GET /chat/conversas/<id>
    return RespostaFalsa(200, {..._conversa(7), 'mensagens': historico});
  }
}

RespostaFalsa _ok(
  int id,
  String texto, {
  int flashcards = 0,
  int? questionario,
  int usadas = 1,
}) => RespostaFalsa(201, {
  'mensagem': _msg(id, 'assistente', texto, questionario: questionario),
  'id_questionario': questionario,
  'flashcards_criados': flashcards,
  'uso': {'mensagens_hoje': usadas, 'limite_diario': 30},
});

({ProviderContainer container, AdaptadorFalso adaptador}) _montar(
  _Servidor servidor,
) {
  final adaptador = AdaptadorFalso(servidor.responder);
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  final container = ProviderContainer.test(
    overrides: [
      chatRepositoryProvider.overrideWithValue(ChatRepository(ApiClient(dio))),
      relogioChatProvider.overrideWithValue(() => _agora),
    ],
  );
  return (container: container, adaptador: adaptador);
}

Future<EstadoChat> _abrir(ProviderContainer container) {
  container.listen(chatProvider, (_, _) {});
  return container.read(chatProvider.future);
}

EstadoChat _estado(ProviderContainer container) =>
    container.read(chatProvider).requireValue;

void main() {
  test('abre a conversa mais recente com o histórico', () async {
    final servidor = _Servidor(
      conversas: [_conversa(7), _conversa(3)],
      historico: [_msg(1, 'usuario', 'Oi'), _msg(2, 'assistente', 'Olá!')],
      aoEnviar: (_, _) async => _ok(3, 'x'),
    );
    final (:container, :adaptador) = _montar(servidor);

    final estado = await _abrir(container);

    expect(estado.conversa?.id, 7);
    expect(estado.mensagens.map((m) => m.conteudo), ['Oi', 'Olá!']);
    expect(adaptador.requisicoes.map((r) => r.path), [
      '/chat/conversas',
      '/chat/conversas/7',
    ]);
  });

  test('sem conversas, não cria nada até o primeiro envio', () async {
    final servidor = _Servidor(aoEnviar: (_, _) async => _ok(2, 'Olá!'));
    final (:container, :adaptador) = _montar(servidor);

    final estado = await _abrir(container);
    expect(estado.conversa, isNull);
    expect(estado.mensagens, isEmpty);
    expect(adaptador.chamadasPara('/chat/conversas'), 1); // só o GET

    final enviou = await container.read(chatProvider.notifier).enviar('Oi');

    expect(enviou, isTrue);
    expect(adaptador.requisicoes.map((r) => '${r.method} ${r.path}'), [
      'GET /chat/conversas',
      'POST /chat/conversas',
      'POST /chat/conversas/99/mensagens',
    ]);
    expect(_estado(container).conversa?.id, 99);
  });

  test('envio com sucesso acrescenta pergunta e resposta', () async {
    final servidor = _Servidor(
      conversas: [_conversa(7, assunto: 4)],
      aoEnviar: (_, _) async =>
          _ok(20, 'Questionário salvo', flashcards: 5, questionario: 33),
    );
    final (:container, adaptador: _) = _montar(servidor);
    await _abrir(container);

    final enviou = await container
        .read(chatProvider.notifier)
        .enviar('  Gere questões  ');

    final estado = _estado(container);
    expect(enviou, isTrue);
    expect(estado.enviando, isFalse);
    expect(estado.mensagens.map((m) => m.conteudo), [
      'Gere questões',
      'Questionário salvo',
    ]);
    expect(estado.mensagens.last.idQuestionarioGerado, 33);
    expect(estado.flashcardsPorMensagem, {20: 5});
    // A pergunta do aluno tem id local negativo (o POST não a devolve).
    expect(estado.mensagens.first.id, isNegative);
  });

  test('429 bloqueia o envio até o fim do dia do aluno', () async {
    const aviso =
        'Você atingiu o limite de 30 usos da IA por dia. Volte amanhã!';
    final servidor = _Servidor(
      conversas: [_conversa(7)],
      aoEnviar: (_, _) async => const RespostaFalsa(429, {'erro': aviso}),
    );
    final (:container, :adaptador) = _montar(servidor);
    await _abrir(container);

    final enviou = await container.read(chatProvider.notifier).enviar('Oi');

    final estado = _estado(container);
    expect(enviou, isFalse);
    expect(estado.avisoLimite, aviso);
    expect(estado.bloqueadoAte, _fimDoDia);
    expect(estado.limiteAtingido(_agora), isTrue);
    expect(estado.limiteAtingido(_fimDoDia), isFalse);
    expect(estado.erroEnvio, isNull); // não é falha genérica
    expect(estado.enviando, isFalse);

    // Bloqueado: um novo envio nem chega à rede.
    final chamadas = adaptador.requisicoes.length;
    expect(
      await container.read(chatProvider.notifier).enviar('De novo'),
      isFalse,
    );
    expect(adaptador.requisicoes.length, chamadas);
  });

  test('a última mensagem permitida do dia já bloqueia com o aviso', () async {
    final servidor = _Servidor(
      conversas: [_conversa(7)],
      aoEnviar: (_, _) async => _ok(20, 'Última', usadas: 30),
    );
    final (:container, adaptador: _) = _montar(servidor);
    await _abrir(container);

    expect(await container.read(chatProvider.notifier).enviar('Oi'), isTrue);

    final estado = _estado(container);
    expect(estado.mensagens, hasLength(2));
    expect(estado.limiteAtingido(_agora), isTrue);
    expect(estado.avisoLimite, contains('limite de 30 usos da IA'));
  });

  test('502 guarda o erro, não bloqueia e permite tentar de novo', () async {
    var tentativas = 0;
    final servidor = _Servidor(
      conversas: [_conversa(7)],
      aoEnviar: (_, _) async {
        tentativas++;
        return tentativas == 1
            ? const RespostaFalsa(502, {'erro': 'detalhe técnico'})
            : _ok(20, 'Agora foi');
      },
    );
    final (:container, adaptador: _) = _montar(servidor);
    await _abrir(container);
    final controller = container.read(chatProvider.notifier);

    expect(await controller.enviar('Oi'), isFalse);

    var estado = _estado(container);
    expect((estado.erroEnvio as ApiException).falhaDaIa, isTrue);
    expect(
      ApiException.mensagemParaIa(estado.erroEnvio!),
      ApiException.mensagemFalhaIa,
    );
    expect(estado.ultimoTexto, 'Oi');
    expect(estado.enviando, isFalse);
    expect(estado.limiteAtingido(_agora), isFalse);
    expect(estado.mensagens, isEmpty);

    expect(await controller.enviar(estado.ultimoTexto!), isTrue);
    estado = _estado(container);
    expect(estado.erroEnvio, isNull);
    expect(estado.mensagens.map((m) => m.conteudo), ['Oi', 'Agora foi']);
  });

  test('tempo esgotado: recupera a resposta que o back-end gravou', () async {
    final servidor = _Servidor(
      conversas: [_conversa(7)],
      aoEnviar: (opcoes, servidor) async {
        // O back-end terminou e gravou, mas a resposta não chegou ao app.
        servidor.historico
          ..add(_msg(1, 'usuario', 'Oi'))
          ..add(_msg(2, 'assistente', 'Olá!'));
        throw DioException(
          requestOptions: opcoes,
          type: DioExceptionType.receiveTimeout,
        );
      },
    );
    final (:container, adaptador: _) = _montar(servidor);
    await _abrir(container);

    final enviou = await container.read(chatProvider.notifier).enviar('Oi');

    final estado = _estado(container);
    expect(enviou, isTrue);
    expect(estado.erroEnvio, isNull);
    expect(estado.mensagens.map((m) => m.conteudo), ['Oi', 'Olá!']);
  });

  test('tempo esgotado sem nada gravado vira erro com reenvio', () async {
    final servidor = _Servidor(
      conversas: [_conversa(7)],
      aoEnviar: (opcoes, _) async => throw DioException(
        requestOptions: opcoes,
        type: DioExceptionType.receiveTimeout,
      ),
    );
    final (:container, adaptador: _) = _montar(servidor);
    await _abrir(container);

    final enviou = await container.read(chatProvider.notifier).enviar('Oi');

    final estado = _estado(container);
    expect(enviou, isFalse);
    expect(estado.erroEnvio, isA<ApiException>());
    expect(estado.ultimoTexto, 'Oi');
    expect(estado.mensagens, isEmpty);
  });

  test('texto vazio ou acima de 4000 caracteres nem chega à rede', () async {
    final servidor = _Servidor(
      conversas: [_conversa(7)],
      aoEnviar: (_, _) async => _ok(20, 'x'),
    );
    final (:container, :adaptador) = _montar(servidor);
    await _abrir(container);
    final chamadas = adaptador.requisicoes.length;
    final controller = container.read(chatProvider.notifier);

    expect(await controller.enviar('   '), isFalse);
    expect(await controller.enviar('a' * 4001), isFalse);
    expect(adaptador.requisicoes.length, chamadas);
  });

  test('nova conversa com assunto cria a conversa ligada a ele', () async {
    final servidor = _Servidor(
      conversas: [_conversa(7)],
      historico: [_msg(1, 'usuario', 'Oi')],
      aoEnviar: (_, _) async => _ok(20, 'x'),
    );
    final (:container, :adaptador) = _montar(servidor);
    await _abrir(container);

    final erro = await container
        .read(chatProvider.notifier)
        .novaConversa(idAssunto: 4);

    expect(erro, isNull);
    final estado = _estado(container);
    expect(estado.conversa?.id, 99);
    expect(estado.mensagens, isEmpty);
    final post = adaptador.requisicoes.last;
    expect(post.method, 'POST');
    expect(post.data, {'id_assunto': 4});
  });
}
