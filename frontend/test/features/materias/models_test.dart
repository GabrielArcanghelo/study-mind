import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/features/anotacoes/data/models/anotacao.dart';
import 'package:study_mind/features/materias/data/models/assunto.dart';
import 'package:study_mind/features/materias/data/models/materia.dart';
import 'package:study_mind/features/materias/data/models/sugestao_assunto.dart';

void main() {
  group('Materia', () {
    test('fromJson/toJson com cor', () {
      final json = {'id': 3, 'nome': 'Cálculo', 'cor': '#1E88E5'};
      final materia = Materia.fromJson(json);

      expect(materia.id, 3);
      expect(materia.nome, 'Cálculo');
      expect(materia.cor, '#1E88E5');
      expect(materia.toJson(), json);
    });

    test('cor nula', () {
      final materia = Materia.fromJson({
        'id': 1,
        'nome': 'Física',
        'cor': null,
      });
      expect(materia.cor, isNull);
    });
  });

  group('Assunto', () {
    test('fromJson/toJson', () {
      final json = {'id': 7, 'nome': 'Limites', 'descricao': 'Noções básicas'};
      final assunto = Assunto.fromJson(json);

      expect(assunto.nome, 'Limites');
      expect(assunto.descricao, 'Noções básicas');
      expect(assunto.toJson(), json);
    });

    test('descrição nula', () {
      final assunto = Assunto.fromJson({
        'id': 1,
        'nome': 'Derivadas',
        'descricao': null,
      });
      expect(assunto.descricao, isNull);
    });
  });

  group('Anotacao', () {
    test('resposta completa do detalhe', () {
      final anotacao = Anotacao.fromJson({
        'id': 9,
        'titulo': 'Resumo',
        'conteudo': 'Texto',
        'origem': 'ia',
        'criado_em': '2026-10-13T14:30:00Z',
        'atualizado_em': '2026-10-13T15:00:00Z',
      });

      expect(anotacao.geradaPorIa, isTrue);
      expect(anotacao.criadoEm, DateTime.utc(2026, 10, 13, 14, 30));
      expect(anotacao.atualizadoEm, DateTime.utc(2026, 10, 13, 15));
    });

    test('resposta do POST não traz atualizado_em', () {
      final anotacao = Anotacao.fromJson({
        'id': 1,
        'titulo': 'T',
        'conteudo': 'C',
        'origem': 'usuario',
        'criado_em': '2026-10-13T14:30:00Z',
      });

      expect(anotacao.origem, OrigemAnotacao.usuario);
      expect(anotacao.atualizadoEm, isNull);
    });

    test('resposta do PUT não traz origem nem criado_em', () {
      final anotacao = Anotacao.fromJson({
        'id': 1,
        'titulo': 'T',
        'conteudo': 'C',
        'atualizado_em': '2026-10-13T15:00:00Z',
      });

      expect(anotacao.origem, isNull);
      expect(anotacao.geradaPorIa, isFalse);
      expect(anotacao.criadoEm, isNull);
    });

    test('toJson mantém as datas em UTC com Z', () {
      final anotacao = Anotacao.fromJson({
        'id': 1,
        'titulo': 'T',
        'conteudo': 'C',
        'origem': 'usuario',
        'criado_em': '2026-10-13T14:30:00Z',
      });
      expect(anotacao.toJson()['criado_em'], '2026-10-13T14:30:00.000Z');
    });
  });

  group('AnotacaoResumo', () {
    test('fromJson não exige conteúdo', () {
      final resumo = AnotacaoResumo.fromJson({
        'id': 4,
        'titulo': 'Aula 1',
        'origem': 'usuario',
        'atualizado_em': '2026-10-13T14:30:00Z',
      });

      expect(resumo.titulo, 'Aula 1');
      expect(resumo.atualizadoEm, DateTime.utc(2026, 10, 13, 14, 30));
    });
  });

  group('SugestaoAssunto', () {
    test('fromJson com ja_existe e toJsonLote só com nome e descrição', () {
      final sugestao = SugestaoAssunto.fromJson({
        'nome': 'Frações',
        'descricao': 'Partes de um todo.',
        'ja_existe': true,
      });

      expect(sugestao.nome, 'Frações');
      expect(sugestao.descricao, 'Partes de um todo.');
      expect(sugestao.jaExiste, isTrue);
      expect(sugestao.toJsonLote(), {
        'nome': 'Frações',
        'descricao': 'Partes de um todo.',
      });
    });

    test('descrição nula e ja_existe ausente viram null e false', () {
      final sugestao = SugestaoAssunto.fromJson({
        'nome': 'Porcentagem',
        'descricao': null,
      });

      expect(sugestao.descricao, isNull);
      expect(sugestao.jaExiste, isFalse);
    });
  });
}
