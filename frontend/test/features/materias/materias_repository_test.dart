import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_exception.dart';
import 'package:study_mind/features/materias/data/materias_repository.dart';
import 'package:study_mind/features/materias/data/models/sugestao_assunto.dart';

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

  test('sugerirAssuntosDePdf envia o PDF em multipart no campo arquivo', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(200, {
        'sugestoes': [
          {'nome': 'Frações', 'descricao': null, 'ja_existe': true},
          {'nome': 'Porcentagem', 'descricao': 'Razões.', 'ja_existe': false},
        ],
        'uso': {'usos_hoje': 1, 'limite_diario': 30},
      }),
    );

    final sugestoes = await cenario.repositorio.sugerirAssuntosDePdf(
      materiaId: 3,
      bytes: [37, 80, 68, 70, 45],
      nomeArquivo: 'aula.pdf',
    );

    final requisicao = cenario.adaptador.requisicoes.single;
    expect(requisicao.method, 'POST');
    expect(requisicao.path, '/materias/3/assuntos/sugerir-pdf');
    expect(requisicao.receiveTimeout, ApiClient.timeoutIa);
    expect(requisicao.sendTimeout, ApiClient.timeoutEnvioArquivo);
    final formulario = requisicao.data as FormData;
    final arquivo = formulario.files.single;
    expect(arquivo.key, 'arquivo');
    expect(arquivo.value.filename, 'aula.pdf');
    expect(arquivo.value.contentType.toString(), 'application/pdf');
    expect(sugestoes.map((s) => s.nome), ['Frações', 'Porcentagem']);
    expect(sugestoes.first.jaExiste, isTrue);
  });

  test('criarAssuntosEmLote envia só nome e descrição dos escolhidos', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(201, [
        {'id': 10, 'nome': 'Porcentagem', 'descricao': 'Razões.'},
      ]),
    );

    final criados = await cenario.repositorio.criarAssuntosEmLote(
      materiaId: 3,
      assuntos: const [
        SugestaoAssunto(nome: 'Porcentagem', descricao: 'Razões.'),
      ],
    );

    final requisicao = cenario.adaptador.requisicoes.single;
    expect(requisicao.path, '/materias/3/assuntos/lote');
    expect(requisicao.data, {
      'assuntos': [
        {'nome': 'Porcentagem', 'descricao': 'Razões.'},
      ],
    });
    expect(criados.single.id, 10);
  });

  test('PDF sem assuntos (422) vira ApiException com a mensagem', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(422, {
        'erro': 'Não encontramos assuntos de estudo neste PDF.',
      }),
    );

    expect(
      () => cenario.repositorio.sugerirAssuntosDePdf(
        materiaId: 3,
        bytes: [37, 80, 68, 70, 45],
        nomeArquivo: 'aula.pdf',
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 422)
            .having((e) => e.falhaPassageira, 'falhaPassageira', isFalse),
      ),
    );
  });
}
