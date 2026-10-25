import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/features/anotacoes/data/anotacoes_repository.dart';
import 'package:study_mind/features/anotacoes/data/models/anotacao.dart';

import '../../helpers/fakes.dart';

({AnotacoesRepository repositorio, AdaptadorFalso adaptador}) _montar(
  Future<RespostaFalsa> Function(RequestOptions) servidor,
) {
  final adaptador = AdaptadorFalso(servidor);
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  return (
    repositorio: AnotacoesRepository(ApiClient(dio)),
    adaptador: adaptador,
  );
}

void main() {
  test('listar usa o caminho aninhado e devolve resumos', () async {
    final cenario = _montar((_) async => const RespostaFalsa(200, [
          {
            'id': 1,
            'titulo': 'Aula 1',
            'origem': 'usuario',
            'atualizado_em': '2026-10-13T14:30:00Z',
          },
        ]));

    final lista = await cenario.repositorio.listar(materiaId: 2, assuntoId: 5);

    expect(lista.single.titulo, 'Aula 1');
    expect(
      cenario.adaptador.requisicoes.single.path,
      '/materias/2/assuntos/5/anotacoes',
    );
  });

  test('criar envia só título e conteúdo (sem origem nem datas)', () async {
    final cenario = _montar((_) async => const RespostaFalsa(201, {
          'id': 10,
          'titulo': 'Nova',
          'conteudo': 'Texto',
          'origem': 'usuario',
          'criado_em': '2026-10-13T14:30:00Z',
        }));

    final anotacao = await cenario.repositorio.criar(
      materiaId: 2,
      assuntoId: 5,
      titulo: ' Nova ',
      conteudo: ' Texto ',
    );

    final requisicao = cenario.adaptador.requisicoes.single;
    expect(requisicao.method, 'POST');
    expect(requisicao.data, {'titulo': 'Nova', 'conteudo': 'Texto'});
    expect(anotacao.origem, OrigemAnotacao.usuario);
    expect(anotacao.atualizadoEm, isNull);
  });

  test('buscar, atualizar e excluir usam /anotacoes/<id>', () async {
    final cenario = _montar((opcoes) async => switch (opcoes.method) {
          'DELETE' => const RespostaFalsa(204),
          _ => const RespostaFalsa(200, {
              'id': 10,
              'titulo': 'T',
              'conteudo': 'C',
              'atualizado_em': '2026-10-13T15:00:00Z',
            }),
        });

    await cenario.repositorio.buscar(10);
    await cenario.repositorio.atualizar(id: 10, titulo: 'T', conteudo: 'C');
    await cenario.repositorio.excluir(10);

    final metodos = cenario.adaptador.requisicoes.map((r) => r.method);
    expect(metodos, ['GET', 'PUT', 'DELETE']);
    expect(
      cenario.adaptador.requisicoes.map((r) => r.path).toSet(),
      {'/anotacoes/10'},
    );
  });
}
