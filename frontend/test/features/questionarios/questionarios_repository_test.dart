import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/theme/dificuldade.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/utils/banca.dart';
import 'package:study_mind/features/questionarios/data/models/questionario.dart';
import 'package:study_mind/features/questionarios/data/questionarios_repository.dart';

import '../../helpers/fakes.dart';

({QuestionariosRepository repositorio, AdaptadorFalso adaptador}) _montar(
  Future<RespostaFalsa> Function(RequestOptions) servidor,
) {
  final adaptador = AdaptadorFalso(servidor);
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  return (
    repositorio: QuestionariosRepository(ApiClient(dio)),
    adaptador: adaptador,
  );
}

const _questionario = Questionario(
  id: 7,
  questoes: [
    Questao(id: 31, enunciado: 'Q1', alternativas: ['A', 'B', 'C', 'D']),
    Questao(id: 32, enunciado: 'Q2', alternativas: ['A', 'B', 'C', 'D']),
    Questao(id: 33, enunciado: 'Q3', alternativas: ['A', 'B', 'C', 'D']),
  ],
);

const _correcao = {
  'id_tentativa': 1,
  'pontuacao': 33.33,
  'acertos': 1,
  'total_questoes': 3,
  'detalhes': [],
};

void main() {
  test('gerar envia a quantidade e espera 120 s (rota de IA)', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(201, {
        'id': 7,
        'questoes': [
          {
            'id': 31,
            'enunciado': 'Q1',
            'alternativas': ['A', 'B', 'C', 'D'],
          },
        ],
      }),
    );

    final questionario = await cenario.repositorio.gerar(
      materiaId: 2,
      assuntoId: 5,
      quantidade: 20,
    );

    final requisicao = cenario.adaptador.requisicoes.single;
    expect(requisicao.path, '/materias/2/assuntos/5/questionarios/gerar');
    expect(requisicao.data, {'quantidade': 20, 'dificuldade': 'medio'});
    expect(requisicao.receiveTimeout, const Duration(seconds: 120));
    expect(questionario.id, 7);
  });

  test('gerar envia o nível de dificuldade escolhido', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(201, {
        'id': 7,
        'dificuldade': 'facil',
        'questoes': [],
      }),
    );

    final questionario = await cenario.repositorio.gerar(
      materiaId: 2,
      assuntoId: 5,
      quantidade: 5,
      dificuldade: Dificuldade.facil,
    );

    expect(cenario.adaptador.requisicoes.single.data, {
      'quantidade': 5,
      'dificuldade': 'facil',
    });
    expect(questionario.dificuldade, Dificuldade.facil);
  });

  test('gerar envia a banca conhecida sem formato', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(201, {
        'id': 7,
        'banca': 'Cebraspe',
        'questoes': [
          {
            'id': 31,
            'enunciado': 'Afirmação',
            'alternativas': ['Certo', 'Errado'],
          },
        ],
      }),
    );

    final questionario = await cenario.repositorio.gerar(
      materiaId: 2,
      assuntoId: 5,
      quantidade: 5,
      estilo: const EstiloBanca(banca: 'Cebraspe'),
    );

    expect(cenario.adaptador.requisicoes.single.data, {
      'quantidade': 5,
      'dificuldade': 'medio',
      'banca': 'Cebraspe',
    });
    expect(questionario.banca, 'Cebraspe');
    expect(questionario.questoes.single.alternativas, ['Certo', 'Errado']);
  });

  test('gerar envia outra banca com o formato escolhido', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(201, {'id': 7, 'questoes': []}),
    );

    await cenario.repositorio.gerar(
      materiaId: 2,
      assuntoId: 5,
      quantidade: 5,
      estilo: const EstiloBanca(
        banca: 'IBFC',
        formato: FormatoAlternativas.quatro,
      ),
    );

    expect(cenario.adaptador.requisicoes.single.data, {
      'quantidade': 5,
      'dificuldade': 'medio',
      'banca': 'IBFC',
      'formato_alternativas': 'quatro',
    });
  });

  test('listar e buscar usam os caminhos corretos', () async {
    final cenario = _montar(
      (opcoes) async => opcoes.path.startsWith('/materias')
          ? const RespostaFalsa(200, [])
          : const RespostaFalsa(200, {'id': 7, 'questoes': []}),
    );

    await cenario.repositorio.listar(materiaId: 2, assuntoId: 5);
    await cenario.repositorio.buscar(7);

    expect(cenario.adaptador.requisicoes.map((r) => r.path), [
      '/materias/2/assuntos/5/questionarios',
      '/questionarios/7',
    ]);
  });

  test(
    'responder envia uma entrada por questão, com null nas em branco',
    () async {
      final cenario = _montar((_) async => const RespostaFalsa(200, _correcao));

      final resultado = await cenario.repositorio.responder(
        questionario: _questionario,
        escolhas: {33: 'C', 31: 'A'},
      );

      final requisicao = cenario.adaptador.requisicoes.single;
      expect(requisicao.path, '/questionarios/7/responder');
      expect(requisicao.data, {
        'respostas': [
          {'id_questao': 31, 'alternativa_selecionada': 'A'},
          {'id_questao': 32, 'alternativa_selecionada': null},
          {'id_questao': 33, 'alternativa_selecionada': 'C'},
        ],
      });
      expect(resultado.pontuacao, 33.33);
    },
  );

  test('responder nunca repete id_questao nem envia questão de fora', () async {
    final cenario = _montar((_) async => const RespostaFalsa(200, _correcao));

    // 99 não pertence ao questionário: não deve ir para o back-end.
    await cenario.repositorio.responder(
      questionario: _questionario,
      escolhas: {31: 'A', 99: 'X'},
    );

    final respostas =
        (cenario.adaptador.requisicoes.single.data
                as Map<String, dynamic>)['respostas']
            as List<dynamic>;
    final ids = respostas.map((r) => (r as Map<String, dynamic>)['id_questao']);
    expect(ids, [31, 32, 33]);
    expect(ids.toSet().length, ids.length);
  });
}
