import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/theme/dificuldade.dart';
import 'package:study_mind/features/questionarios/data/models/questionario.dart';
import 'package:study_mind/features/questionarios/data/models/questionario_resumo.dart';
import 'package:study_mind/features/questionarios/data/models/resultado_questionario.dart';

void main() {
  test('QuestionarioResumo lê criado_em como instante UTC', () {
    final json = {
      'id': 7,
      'origem': 'ia',
      'criado_em': '2026-10-13T15:04:05Z',
      'total_questoes': 10,
    };
    final resumo = QuestionarioResumo.fromJson(json);

    expect(resumo.criadoEm, DateTime.utc(2026, 10, 13, 15, 4, 5));
    expect(resumo.totalQuestoes, 10);
    expect(resumo.toJson()['criado_em'], '2026-10-13T15:04:05.000Z');
  });

  test('Questionario e QuestionarioResumo: banca da API e nula no genérico', () {
    final comBanca = Questionario.fromJson({
      'id': 7,
      'banca': 'FGV',
      'questoes': [],
    });
    expect(comBanca.banca, 'FGV');
    expect(comBanca.toJson()['banca'], 'FGV');

    final generico = Questionario.fromJson({
      'id': 8,
      'banca': null,
      'questoes': [],
    });
    expect(generico.banca, isNull);
    expect(generico.toJson().containsKey('banca'), isFalse);

    final resumo = QuestionarioResumo.fromJson({
      'id': 7,
      'total_questoes': 5,
      'banca': 'Cebraspe',
    });
    expect(resumo.banca, 'Cebraspe');
    expect(QuestionarioResumo.fromJson({'id': 8, 'total_questoes': 5}).banca, isNull);
  });

  test('QuestionarioResumo: dificuldade da API e nula nos antigos', () {
    final base = {
      'id': 7,
      'origem': 'ia',
      'criado_em': '2026-10-13T15:04:05Z',
      'total_questoes': 10,
    };
    final comNivel = QuestionarioResumo.fromJson({
      ...base,
      'dificuldade': 'medio',
    });
    expect(comNivel.dificuldade, Dificuldade.medio);
    expect(comNivel.toJson()['dificuldade'], 'medio');

    final antigo = QuestionarioResumo.fromJson({...base, 'dificuldade': null});
    expect(antigo.dificuldade, isNull);
    expect(antigo.toJson().containsKey('dificuldade'), isFalse);
  });

  test('Questionario.fromJson / toJson (sem gabarito)', () {
    final json = {
      'id': 7,
      'questoes': [
        {
          'id': 31,
          'enunciado': 'Quanto é 1/2 + 1/2?',
          'alternativas': ['1', '2', '1/4', '0'],
        },
      ],
    };
    final questionario = Questionario.fromJson(json);

    expect(questionario.questoes.single.alternativas, ['1', '2', '1/4', '0']);
    expect(questionario.toJson(), json);
  });

  test('Questionario sem questões (IA não gerou nada válido)', () {
    final questionario = Questionario.fromJson({'id': 8, 'questoes': []});
    expect(questionario.questoes, isEmpty);
  });

  group('ResultadoQuestionario', () {
    final json = {
      'id_tentativa': 4,
      'pontuacao': 66.67,
      'acertos': 2,
      'total_questoes': 3,
      'detalhes': [
        {
          'id_questao': 31,
          'correta': true,
          'alternativa_correta': '1',
          'explicacao': 'Metade mais metade.',
        },
        {
          'id_questao': 32,
          'correta': false,
          'alternativa_correta': 'B',
          'explicacao': null,
        },
      ],
    };

    test('fromJson / toJson', () {
      final resultado = ResultadoQuestionario.fromJson(json);
      expect(resultado.pontuacao, 66.67);
      expect(resultado.detalhes.last.explicacao, isNull);
      expect(resultado.toJson(), json);
    });

    test('pontuação inteira (ex.: 100) vira double', () {
      final resultado = ResultadoQuestionario.fromJson({
        ...json,
        'pontuacao': 100,
      });
      expect(resultado.pontuacao, 100.0);
    });

    test('detalheDa encontra a correção pelo id da questão', () {
      final resultado = ResultadoQuestionario.fromJson(json);
      expect(resultado.detalheDa(32)?.alternativaCorreta, 'B');
      expect(resultado.detalheDa(99), isNull);
    });
  });
}
