import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/features/metas/data/metas_repository.dart';

import '../../helpers/fakes.dart';

void main() {
  test('salvar usa PUT /metas e envia null para remover a meta', () async {
    final adaptador = AdaptadorFalso(
      (_) async => const RespostaFalsa(200, {
        'diaria': {
          'meta_minutos': 30,
          'minutos_estudados': 10,
          'percentual': 33.3,
        },
        'semanal': {
          'meta_minutos': null,
          'minutos_estudados': 10,
          'percentual': null,
        },
        'inicio_semana': '2026-10-12',
      }),
    );
    final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
      ..httpClientAdapter = adaptador;

    final metas = await MetasRepository(ApiClient(dio))
        .salvar(diaria: 30, semanal: null);

    final requisicao = adaptador.requisicoes.single;
    expect((requisicao.method, requisicao.path), ('PUT', '/metas'));
    // As duas chaves vão sempre: null é "remover", e não "não mudar".
    expect(requisicao.data, {
      'meta_diaria_minutos': 30,
      'meta_semanal_minutos': null,
    });
    expect(metas.diaria.percentual, 33.3);
    expect(metas.semanal.definida, isFalse);
  });
}
