import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_exception.dart';
import 'package:study_mind/features/chat/data/chat_repository.dart';

import '../../helpers/fakes.dart';

({ChatRepository repositorio, AdaptadorFalso adaptador}) _montar(
  Future<RespostaFalsa> Function(RequestOptions) servidor,
) {
  final adaptador = AdaptadorFalso(servidor);
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  return (repositorio: ChatRepository(ApiClient(dio)), adaptador: adaptador);
}

const _mensagemIa = {
  'id': 12,
  'papel': 'assistente',
  'conteudo': 'Olá!',
  'intencao': 'conversa',
  'id_questionario_gerado': null,
  'criado_em': '2026-10-14T15:30:00Z',
};

void main() {
  test('enviarMensagem envia o conteúdo e espera 120 s (rota de IA)', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(201, {
        'mensagem': _mensagemIa,
        'id_questionario': null,
        'flashcards_criados': 0,
        'uso': {'mensagens_hoje': 1, 'limite_diario': 30},
      }),
    );

    final resposta = await cenario.repositorio.enviarMensagem(
      conversaId: 3,
      conteudo: 'Explique frações',
    );

    final requisicao = cenario.adaptador.requisicoes.single;
    expect(requisicao.method, 'POST');
    expect(requisicao.path, '/chat/conversas/3/mensagens');
    expect(requisicao.data, {'conteudo': 'Explique frações'});
    expect(requisicao.receiveTimeout, ApiClient.timeoutIa);
    expect(resposta.mensagem.conteudo, 'Olá!');
  });

  test('429 chega como limite diário, com a mensagem do back-end', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(429, {
        'erro': 'Você atingiu o limite de 30 usos da IA por dia. Volte amanhã!',
      }),
    );

    await expectLater(
      cenario.repositorio.enviarMensagem(conversaId: 3, conteudo: 'oi'),
      throwsA(
        isA<ApiException>()
            .having(
              (e) => e.limiteDiarioAtingido,
              'limiteDiarioAtingido',
              isTrue,
            )
            .having((e) => e.mensagem, 'mensagem', contains('30 usos da IA')),
      ),
    );
  });

  test('502 chega como falha da IA', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(502, {'erro': 'detalhe técnico'}),
    );

    await expectLater(
      cenario.repositorio.enviarMensagem(conversaId: 3, conteudo: 'oi'),
      throwsA(
        isA<ApiException>().having((e) => e.falhaDaIa, 'falhaDaIa', isTrue),
      ),
    );
  });

  test(
    'criarConversa sem assunto envia corpo vazio; com assunto, o id',
    () async {
      final cenario = _montar(
        (_) async => const RespostaFalsa(201, {
          'id': 5,
          'titulo': null,
          'id_assunto': 9,
          'atualizado_em': '2026-10-14T15:30:00Z',
        }),
      );

      await cenario.repositorio.criarConversa();
      final conversa = await cenario.repositorio.criarConversa(idAssunto: 9);

      final corpos = cenario.adaptador.requisicoes.map((r) => r.data).toList();
      expect(corpos, [
        <String, dynamic>{},
        {'id_assunto': 9},
      ]);
      expect(conversa.idAssunto, 9);
    },
  );

  test('buscarConversa devolve a conversa e o histórico em ordem', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(200, {
        'id': 5,
        'titulo': 'Oi',
        'id_assunto': null,
        'atualizado_em': '2026-10-14T15:30:00Z',
        'mensagens': [
          {
            'id': 1,
            'papel': 'usuario',
            'conteudo': 'Oi',
            'intencao': 'conversa',
            'id_questionario_gerado': null,
            'criado_em': '2026-10-14T15:29:00Z',
          },
          _mensagemIa,
        ],
      }),
    );

    final historico = await cenario.repositorio.buscarConversa(5);

    expect(historico.conversa.id, 5);
    expect(historico.mensagens.map((m) => m.id), [1, 12]);
  });
}
