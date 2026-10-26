import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/features/dashboard/data/dashboard_repository.dart';

import '../../helpers/fakes.dart';

void main() {
  test('obter usa GET /dashboard com o timeout padrão', () async {
    final adaptador = AdaptadorFalso(
      (_) async => const RespostaFalsa(200, {
        'sequencia': {
          'sequencia_atual': 0,
          'maior_sequencia': 0,
          'ultimo_dia_estudado': null,
          'estudou_hoje': false,
          'em_risco': false,
        },
        'metas': {
          'diaria': {
            'meta_minutos': null,
            'minutos_estudados': 0,
            'percentual': null,
          },
          'semanal': {
            'meta_minutos': null,
            'minutos_estudados': 0,
            'percentual': null,
          },
          'inicio_semana': '2026-10-12',
        },
        'materias': [],
      }),
    );
    final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
      ..httpClientAdapter = adaptador;

    final dashboard = await DashboardRepository(ApiClient(dio)).obter();

    final requisicao = adaptador.requisicoes.single;
    expect((requisicao.method, requisicao.path), ('GET', '/dashboard'));
    expect(requisicao.receiveTimeout, ApiClient.timeoutPadrao);
    expect(dashboard.materias, isEmpty);
  });
}
