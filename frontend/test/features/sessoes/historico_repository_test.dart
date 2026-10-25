import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_exception.dart';
import 'package:study_mind/features/sessoes/data/models/pagina_historico.dart';
import 'package:study_mind/features/sessoes/data/models/sessao.dart';
import 'package:study_mind/features/sessoes/data/sessoes_repository.dart';

import '../../helpers/fakes.dart';
import 'json_sessao.dart';

/// Formato real de `historico_sessoes` (backend/app/routes/sessoes.py).
Map<String, dynamic> jsonPagina({
  List<Map<String, dynamic>>? itens,
  int total = 1,
  int tempo = 3600,
  int offset = 0,
}) =>
    {
      'itens': itens ?? [jsonSessao(status: 'concluida')],
      'total': total,
      'tempo_total_segundos': tempo,
      'limite': 20,
      'offset': offset,
    };

void main() {
  late AdaptadorFalso adaptador;
  late SessoesRepository repositorio;

  void servidor(RespostaFalsa Function(RequestOptions opcoes) responder) {
    adaptador = AdaptadorFalso((opcoes) async => responder(opcoes));
    final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
      ..httpClientAdapter = adaptador;
    repositorio = SessoesRepository(ApiClient(dio));
  }

  group('PaginaHistorico.fromJson', () {
    test('espelha a resposta de GET /sessoes/historico', () {
      final pagina =
          PaginaHistorico.fromJson(jsonPagina(total: 37, tempo: 5400));

      expect(pagina.itens.single.status, StatusSessao.concluida);
      expect(pagina.total, 37);
      expect(pagina.tempoTotal, const Duration(minutes: 90));
      expect((pagina.limite, pagina.offset), (20, 0));
    });
  });

  group('SessoesRepository.historico', () {
    test('envia filtros, datas com Z sem milissegundos e paginação', () async {
      servidor((_) => RespostaFalsa(200, jsonPagina()));

      final pagina = await repositorio.historico(
        idMateria: 3,
        status: StatusSessao.concluida,
        de: DateTime.utc(2026, 10, 13, 3, 0, 0, 123),
        ate: DateTime.utc(2026, 10, 15, 3),
        offset: 20,
      );

      final requisicao = adaptador.requisicoes.single;
      expect(
        (requisicao.method, requisicao.path),
        ('GET', '/sessoes/historico'),
      );
      expect(requisicao.queryParameters, {
        'id_materia': 3,
        'status': 'concluida',
        'de': '2026-10-13T03:00:00Z',
        'ate': '2026-10-15T03:00:00Z',
        'limite': limiteDoHistorico,
        'offset': 20,
      });
      expect(pagina.total, 1);
    });

    test('sem filtros envia só a paginação', () async {
      servidor(
        (_) => RespostaFalsa(200, jsonPagina(itens: [], total: 0, tempo: 0)),
      );

      final pagina = await repositorio.historico();

      expect(adaptador.requisicoes.single.queryParameters, {
        'limite': limiteDoHistorico,
        'offset': 0,
      });
      expect(pagina.itens, isEmpty);
      expect(pagina.tempoTotal, Duration.zero);
    });

    test('erro 400 do back-end vira ApiException com a mensagem', () async {
      servidor((_) => const RespostaFalsa(400, {'erro': 'status inválido.'}));

      expect(
        repositorio.historico(status: StatusSessao.pendente),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.mensagem, 'mensagem', 'status inválido.'),
        ),
      );
    });
  });
}
