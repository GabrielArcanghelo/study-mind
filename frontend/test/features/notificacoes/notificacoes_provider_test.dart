import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/features/notificacoes/data/notificacoes_repository.dart';
import 'package:study_mind/features/notificacoes/providers/notificacoes_provider.dart';

import '../../helpers/fakes.dart';

Map<String, dynamic> _json(int id, {bool lida = false}) => {
  'id': id,
  'tipo': 'lembrete',
  'titulo': 'Notificação $id',
  'corpo': 'Corpo',
  'status': 'enviada',
  'id_sessao_estudo': null,
  'agendado_para': '2026-10-14T15:00:00Z',
  'enviado_em': '2026-10-14T15:00:01Z',
  'lida': lida,
  'lida_em': lida ? '2026-10-14T15:05:00Z' : null,
};

/// Servidor falso com a lista em memória. `POST /notificacoes/lidas` aplica
/// a marcação como o back-end real (só os ids pedidos).
class _Servidor {
  _Servidor(this.itens, {this.marcarFalha = false});

  final List<Map<String, dynamic>> itens;
  final bool marcarFalha;

  Future<RespostaFalsa> responder(RequestOptions opcoes) async {
    if (opcoes.path == '/notificacoes/lidas') {
      if (marcarFalha) {
        return const RespostaFalsa(500, {'erro': 'Erro interno.'});
      }
      final ids = ((opcoes.data as Map)['ids'] as List).cast<int>();
      var marcadas = 0;
      for (final item in itens) {
        if (ids.contains(item['id']) && item['lida'] == false) {
          item['lida'] = true;
          marcadas++;
        }
      }
      return RespostaFalsa(200, {'marcadas': marcadas});
    }
    return RespostaFalsa(200, itens);
  }
}

({ProviderContainer container, AdaptadorFalso adaptador}) _montar(
  _Servidor servidor,
) {
  final adaptador = AdaptadorFalso(servidor.responder);
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  final container = ProviderContainer.test(
    overrides: [
      notificacoesRepositoryProvider.overrideWithValue(
        NotificacoesRepository(ApiClient(dio)),
      ),
      intervaloNotificacoesProvider.overrideWithValue(null),
    ],
  );
  container.listen(listaNotificacoesProvider, (_, _) {});
  return (container: container, adaptador: adaptador);
}

List<Map<String, dynamic>> _corpoDasMarcacoes(AdaptadorFalso adaptador) =>
    adaptador.requisicoes
        .where((r) => r.path == '/notificacoes/lidas')
        .map((r) => Map<String, dynamic>.from(r.data as Map))
        .toList();

void main() {
  test('o contador conta só as não lidas do servidor', () async {
    final (:container, adaptador: _) = _montar(
      _Servidor([_json(3), _json(2, lida: true), _json(1)]),
    );

    await container.read(listaNotificacoesProvider.future);

    expect(container.read(contadorNaoLidasProvider), 2);
  });

  test('o contador é 0 enquanto carrega', () {
    final (:container, adaptador: _) = _montar(_Servidor([_json(1)]));

    expect(container.read(contadorNaoLidasProvider), 0);
  });

  test('marcarExibidas envia só os ids exibidos e ainda não lidos', () async {
    final (:container, :adaptador) = _montar(
      _Servidor([_json(3), _json(2, lida: true), _json(1)]),
    );
    final lista = await container.read(listaNotificacoesProvider.future);

    final marcou = await container
        .read(marcarLidasControllerProvider.notifier)
        .marcarExibidas(lista);

    expect(marcou, isTrue);
    expect(_corpoDasMarcacoes(adaptador), [
      {
        'ids': [3, 1],
      },
    ]);
  });

  test('depois de marcar, a lista é recarregada e o contador zera', () async {
    final (:container, adaptador: _) = _montar(_Servidor([_json(2), _json(1)]));
    final lista = await container.read(listaNotificacoesProvider.future);

    await container
        .read(marcarLidasControllerProvider.notifier)
        .marcarExibidas(lista);
    await container.read(listaNotificacoesProvider.future);

    expect(container.read(contadorNaoLidasProvider), 0);
  });

  test('notificação criada depois do carregamento continua não lida', () async {
    final servidor = _Servidor([_json(1)]);
    final (:container, :adaptador) = _montar(servidor);
    final exibidas = await container.read(listaNotificacoesProvider.future);

    // Chega uma nova entre carregar a lista e marcar.
    servidor.itens.insert(0, _json(2));
    await container
        .read(marcarLidasControllerProvider.notifier)
        .marcarExibidas(exibidas);

    expect(_corpoDasMarcacoes(adaptador), [
      {
        'ids': [1],
      },
    ]);
    final atual = await container.read(listaNotificacoesProvider.future);
    expect(atual.firstWhere((n) => n.id == 2).lida, isFalse);
    expect(container.read(contadorNaoLidasProvider), 1);
  });

  test('sem não lidas, não chama a API', () async {
    final (:container, :adaptador) = _montar(_Servidor([_json(1, lida: true)]));
    final lista = await container.read(listaNotificacoesProvider.future);

    final marcou = await container
        .read(marcarLidasControllerProvider.notifier)
        .marcarExibidas(lista);

    expect(marcou, isFalse);
    expect(_corpoDasMarcacoes(adaptador), isEmpty);
  });

  test('falha ao marcar não lança e mantém o contador', () async {
    final (:container, adaptador: _) = _montar(
      _Servidor([_json(1)], marcarFalha: true),
    );
    final lista = await container.read(listaNotificacoesProvider.future);

    final marcou = await container
        .read(marcarLidasControllerProvider.notifier)
        .marcarExibidas(lista);

    expect(marcou, isFalse);
    expect(container.read(contadorNaoLidasProvider), 1);
  });

  test(
    'não reenvia ids já marcados, mesmo se o servidor os devolver não lidos',
    () async {
      // Servidor "teimoso": responde marcadas = 0 e nunca muda o estado.
      final adaptador = AdaptadorFalso(
        (opcoes) async => opcoes.path == '/notificacoes/lidas'
            ? const RespostaFalsa(200, {'marcadas': 0})
            : RespostaFalsa(200, [_json(1)]),
      );
      final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
        ..httpClientAdapter = adaptador;
      final container = ProviderContainer.test(
        overrides: [
          notificacoesRepositoryProvider.overrideWithValue(
            NotificacoesRepository(ApiClient(dio)),
          ),
          intervaloNotificacoesProvider.overrideWithValue(null),
        ],
      );
      container.listen(listaNotificacoesProvider, (_, _) {});
      final lista = await container.read(listaNotificacoesProvider.future);
      final controller = container.read(marcarLidasControllerProvider.notifier);

      await controller.marcarExibidas(lista);
      await controller.marcarExibidas(lista);
      await controller.marcarExibidas(lista);

      expect(_corpoDasMarcacoes(adaptador), hasLength(1));
    },
  );
}
