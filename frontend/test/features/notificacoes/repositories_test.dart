import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_exception.dart';
import 'package:study_mind/features/notificacoes/data/dispositivos_repository.dart';
import 'package:study_mind/features/notificacoes/data/notificacoes_repository.dart';

import '../../helpers/fakes.dart';

({ApiClient api, AdaptadorFalso adaptador}) _montar(
  Future<RespostaFalsa> Function(RequestOptions) servidor,
) {
  final adaptador = AdaptadorFalso(servidor);
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  return (api: ApiClient(dio), adaptador: adaptador);
}

void main() {
  group('NotificacoesRepository', () {
    test('listar lê as notificações em ordem', () async {
      final cenario = _montar(
        (_) async => const RespostaFalsa(200, [
          {
            'id': 2,
            'tipo': 'atrasada',
            'titulo': 'Ei, cadê você? 👀',
            'corpo': 'Atrasada',
            'status': 'enviada',
            'id_sessao_estudo': 9,
            'agendado_para': '2026-10-14T15:00:00Z',
            'enviado_em': '2026-10-14T15:00:01Z',
            'lida': false,
            'lida_em': null,
          },
          {
            'id': 1,
            'tipo': 'lembrete',
            'titulo': 'Lembrete',
            'corpo': 'Corpo',
            'status': 'enviada',
            'id_sessao_estudo': 9,
            'agendado_para': '2026-10-14T14:50:00Z',
            'enviado_em': '2026-10-14T14:50:01Z',
            'lida': true,
            'lida_em': '2026-10-14T14:55:00Z',
          },
        ]),
      );

      final lista = await NotificacoesRepository(cenario.api).listar();

      expect(cenario.adaptador.requisicoes.single.path, '/notificacoes');
      expect(lista.map((n) => n.id), [2, 1]);
      expect(lista.map((n) => n.lida), [false, true]);
    });

    test('marcarComoLidas envia só os ids informados', () async {
      final cenario = _montar(
        (_) async => const RespostaFalsa(200, {'marcadas': 2}),
      );

      final marcadas = await NotificacoesRepository(cenario.api)
          .marcarComoLidas([5, 4]);

      final requisicao = cenario.adaptador.requisicoes.single;
      expect(requisicao.method, 'POST');
      expect(requisicao.path, '/notificacoes/lidas');
      expect(requisicao.data, {
        'ids': [5, 4],
      });
      expect(marcadas, 2);
    });

    test('sem ids não chama a API (o back-end não tem "todas")', () async {
      final cenario = _montar((_) async => const RespostaFalsa(200, {}));

      final marcadas = await NotificacoesRepository(cenario.api)
          .marcarComoLidas([]);

      expect(marcadas, 0);
      expect(cenario.adaptador.requisicoes, isEmpty);
    });
  });

  group('DispositivosRepository', () {
    test('registrar envia token e plataforma', () async {
      final cenario = _montar(
        (_) async =>
            const RespostaFalsa(201, {'id': 1, 'plataforma': 'android'}),
      );

      await DispositivosRepository(cenario.api).registrar(
        tokenFcm: 'abc123',
        plataforma: PlataformaDispositivo.android,
      );

      final requisicao = cenario.adaptador.requisicoes.single;
      expect(requisicao.method, 'POST');
      expect(requisicao.path, '/dispositivos');
      expect(requisicao.data, {'token_fcm': 'abc123', 'plataforma': 'android'});
    });

    test('registrar sem plataforma omite o campo', () async {
      final cenario = _montar((_) async => const RespostaFalsa(201, {'id': 1}));

      await DispositivosRepository(cenario.api).registrar(tokenFcm: 'abc123');

      expect(cenario.adaptador.requisicoes.single.data, {
        'token_fcm': 'abc123',
      });
    });

    test('remover envia o token no corpo do DELETE', () async {
      final cenario = _montar((_) async => const RespostaFalsa(204));

      final removeu = await DispositivosRepository(cenario.api)
          .remover('abc123');

      final requisicao = cenario.adaptador.requisicoes.single;
      expect(requisicao.method, 'DELETE');
      expect(requisicao.path, '/dispositivos');
      expect(requisicao.data, {'token_fcm': 'abc123'});
      expect(removeu, isTrue);
    });

    test('remover um token que já não existe (404) não é erro', () async {
      final cenario = _montar(
        (_) async =>
            const RespostaFalsa(404, {'erro': 'Dispositivo não encontrado.'}),
      );

      final removeu = await DispositivosRepository(cenario.api)
          .remover('abc123');

      expect(removeu, isFalse);
    });

    test('outros erros ao remover sobem', () async {
      final cenario = _montar(
        (_) async => const RespostaFalsa(500, {'erro': 'Erro interno.'}),
      );

      await expectLater(
        DispositivosRepository(cenario.api).remover('abc123'),
        throwsA(isA<ApiException>()),
      );
    });
  });
}
