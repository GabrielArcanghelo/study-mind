import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_exception.dart';
import 'package:study_mind/features/materias/data/materias_repository.dart';

import '../../helpers/fakes.dart';

/// Repository real sobre um ApiClient que fala com um servidor falso.
({MateriasRepository repositorio, AdaptadorFalso adaptador}) _montar(
  Future<RespostaFalsa> Function(RequestOptions) servidor,
) {
  final adaptador = AdaptadorFalso(servidor);
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  return (
    repositorio: MateriasRepository(ApiClient(dio)),
    adaptador: adaptador,
  );
}

void main() {
  test('listarMaterias lê o array de /materias', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(200, [
        {'id': 1, 'nome': 'Cálculo', 'cor': '#E53935'},
        {'id': 2, 'nome': 'Física', 'cor': null},
      ]),
    );

    final materias = await cenario.repositorio.listarMaterias();

    expect(materias.map((m) => m.nome), ['Cálculo', 'Física']);
    expect(cenario.adaptador.requisicoes.single.method, 'GET');
    expect(cenario.adaptador.requisicoes.single.path, '/materias');
  });

  test('criarMateria faz POST com nome sem espaços nas pontas', () async {
    final cenario = _montar(
      (_) async =>
          const RespostaFalsa(201, {'id': 5, 'nome': 'História', 'cor': null}),
    );

    final materia = await cenario.repositorio.criarMateria(nome: '  História ');

    final requisicao = cenario.adaptador.requisicoes.single;
    expect(requisicao.method, 'POST');
    expect(requisicao.data, {'nome': 'História', 'cor': null});
    expect(materia.id, 5);
  });

  test(
    'atualizarMateria usa PUT e envia cor nula para remover a cor',
    () async {
      final cenario = _montar(
        (_) async =>
            const RespostaFalsa(200, {'id': 5, 'nome': 'Geo', 'cor': null}),
      );

      await cenario.repositorio.atualizarMateria(id: 5, nome: 'Geo');

      final requisicao = cenario.adaptador.requisicoes.single;
      expect(requisicao.method, 'PUT');
      expect(requisicao.path, '/materias/5');
      expect(requisicao.data, {'nome': 'Geo', 'cor': null});
    },
  );

  test('excluirMateria aceita 204 sem corpo', () async {
    final cenario = _montar((_) async => const RespostaFalsa(204));

    await cenario.repositorio.excluirMateria(5);

    final requisicao = cenario.adaptador.requisicoes.single;
    expect(requisicao.method, 'DELETE');
    expect(requisicao.path, '/materias/5');
  });

  test(
    '404 vira ApiException com statusCode e a mensagem do back-end',
    () async {
      final cenario = _montar(
        (_) async =>
            const RespostaFalsa(404, {'erro': 'Matéria não encontrada.'}),
      );

      await expectLater(
        cenario.repositorio.excluirMateria(99),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.mensagem, 'mensagem', 'Matéria não encontrada.'),
        ),
      );
    },
  );

  test('assuntos usam o caminho aninhado na matéria', () async {
    final cenario = _montar(
      (opcoes) async => switch (opcoes.method) {
        'GET' => const RespostaFalsa(200, [
          {'id': 1, 'nome': 'Limites', 'descricao': null},
        ]),
        _ => const RespostaFalsa(201, {
          'id': 2,
          'nome': 'Derivadas',
          'descricao': 'Regras',
        }),
      },
    );

    final assuntos = await cenario.repositorio.listarAssuntos(3);
    await cenario.repositorio.criarAssunto(
      materiaId: 3,
      nome: 'Derivadas',
      descricao: '  ',
    );

    expect(assuntos.single.nome, 'Limites');
    expect(cenario.adaptador.requisicoes[0].path, '/materias/3/assuntos');
    final criacao = cenario.adaptador.requisicoes[1];
    expect(criacao.path, '/materias/3/assuntos');
    // Descrição só com espaços vira null.
    expect(criacao.data, {'nome': 'Derivadas', 'descricao': null});
  });

  test(
    'atualizarAssunto e excluirAssunto usam /materias/<m>/assuntos/<id>',
    () async {
      final cenario = _montar(
        (opcoes) async => opcoes.method == 'PUT'
            ? const RespostaFalsa(200, {
                'id': 8,
                'nome': 'Integrais',
                'descricao': null,
              })
            : const RespostaFalsa(204),
      );

      await cenario.repositorio.atualizarAssunto(
        materiaId: 3,
        id: 8,
        nome: 'Integrais',
      );
      await cenario.repositorio.excluirAssunto(materiaId: 3, id: 8);

      expect(cenario.adaptador.requisicoes[0].method, 'PUT');
      expect(cenario.adaptador.requisicoes[0].path, '/materias/3/assuntos/8');
      expect(cenario.adaptador.requisicoes[1].method, 'DELETE');
      expect(cenario.adaptador.requisicoes[1].path, '/materias/3/assuntos/8');
    },
  );
}
