import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_exception.dart';
import 'package:study_mind/features/sessoes/data/models/sessao.dart';
import 'package:study_mind/features/sessoes/data/sessoes_repository.dart';

import '../../helpers/fakes.dart';
import 'json_sessao.dart';

void main() {
  late AdaptadorFalso adaptador;
  late SessoesRepository repositorio;

  void servidor(RespostaFalsa Function(RequestOptions opcoes) responder) {
    adaptador = AdaptadorFalso((opcoes) async => responder(opcoes));
    final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
      ..httpClientAdapter = adaptador;
    repositorio = SessoesRepository(ApiClient(dio));
  }

  test('criar envia as datas em UTC com Z, sem milissegundos', () async {
    servidor((_) => RespostaFalsa(201, jsonSessao(status: 'pendente')));

    await repositorio.criar(
      titulo: '  Cálculo — Limites ',
      idAssunto: 7,
      // 23h30 de Brasília em 13/10.
      inicio: DateTime.utc(2026, 10, 14, 2, 30, 0, 123),
      fim: DateTime.utc(2026, 10, 14, 3, 30),
    );

    final requisicao = adaptador.requisicoes.single;
    expect((requisicao.method, requisicao.path), ('POST', '/sessoes'));
    expect(requisicao.data, {
      'titulo': 'Cálculo — Limites',
      'id_assunto': 7,
      'inicio_previsto': '2026-10-14T02:30:00Z',
      'fim_previsto': '2026-10-14T03:30:00Z',
    });
  });

  test('listar envia os filtros de e status', () async {
    servidor((_) => RespostaFalsa(200, [jsonSessao()]));

    final sessoes = await repositorio.listar(
      de: DateTime.utc(2026, 10, 6, 3),
      status: StatusSessao.emAndamento,
    );

    final requisicao = adaptador.requisicoes.single;
    expect((requisicao.method, requisicao.path), ('GET', '/sessoes'));
    expect(requisicao.queryParameters, {
      'de': '2026-10-06T03:00:00Z',
      'status': 'em_andamento',
    });
    expect(sessoes.single.id, 12);
  });

  test('listar sem filtros não envia parâmetros', () async {
    servidor((_) => const RespostaFalsa(200, []));

    expect(await repositorio.listar(), isEmpty);
    expect(adaptador.requisicoes.single.queryParameters, isEmpty);
  });

  test('iniciar, concluir e cancelar usam POST na rota da ação', () async {
    servidor((_) => RespostaFalsa(200, jsonSessao()));

    await repositorio.iniciar(12);
    await repositorio.concluir(12);
    await repositorio.cancelar(12);

    expect(adaptador.requisicoes.map((r) => '${r.method} ${r.path}'), [
      'POST /sessoes/12/iniciar',
      'POST /sessoes/12/concluir',
      'POST /sessoes/12/cancelar',
    ]);
  });

  test('409 vira ApiException com a mensagem do back-end', () async {
    servidor(
      (_) => const RespostaFalsa(409, {
        'erro': 'Já existe uma sessão em andamento.',
        'id_sessao_em_andamento': 3,
      }),
    );

    expect(
      () => repositorio.iniciar(12),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 409)
            .having(
              (e) => e.mensagem,
              'mensagem',
              'Já existe uma sessão em andamento.',
            ),
      ),
    );
  });

  test('contextoEstudarAgora usa GET /sessoes/estudar-agora', () async {
    servidor(
      (_) => const RespostaFalsa(200, {
        'id_assunto_sugerido': 7,
        'sessao_em_andamento': null,
      }),
    );

    final contexto = await repositorio.contextoEstudarAgora();

    final requisicao = adaptador.requisicoes.single;
    expect(
      (requisicao.method, requisicao.path),
      ('GET', '/sessoes/estudar-agora'),
    );
    expect(contexto.idAssuntoSugerido, 7);
    expect(contexto.sessaoEmAndamento, isNull);
  });

  test('estudarAgora envia só o id do assunto', () async {
    servidor((_) => RespostaFalsa(201, jsonSessao(imediata: true)));

    final sessao = await repositorio.estudarAgora(7);

    final requisicao = adaptador.requisicoes.single;
    expect(
      (requisicao.method, requisicao.path),
      ('POST', '/sessoes/estudar-agora'),
    );
    expect(requisicao.data, {'id_assunto': 7});
    expect(sessao.imediata, isTrue);
  });

  test('estudarAgora com sessão em andamento vira ApiException 409', () async {
    servidor(
      (_) => const RespostaFalsa(409, {
        'erro': 'Já existe uma sessão em andamento.',
        'id_sessao_em_andamento': 3,
      }),
    );

    expect(
      () => repositorio.estudarAgora(7),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
      ),
    );
  });
}
