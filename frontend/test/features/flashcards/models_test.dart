import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/theme/dificuldade.dart';
import 'package:study_mind/core/utils/datas.dart';
import 'package:study_mind/features/flashcards/data/models/cartao_revisao.dart';
import 'package:study_mind/features/flashcards/data/models/flashcard.dart';
import 'package:study_mind/features/flashcards/data/models/qualidade_revisao.dart';
import 'package:study_mind/features/flashcards/data/models/resultado_revisao.dart';

void main() {
  group('Flashcard', () {
    test('fromJson da listagem lê proxima_revisao como data sem fuso', () {
      final json = {
        'id': 12,
        'pergunta': 'P?',
        'resposta': 'R',
        'proxima_revisao': '2026-10-14',
        'repeticoes': 2,
      };
      final card = Flashcard.fromJson(json);

      expect(card.proximaRevisao, const DataCalendario(2026, 10, 14));
      expect(card.repeticoes, 2);
      expect(card.toJson(), json);
    });

    test('dificuldade: lida da API, devolvida no toJson e nula nos antigos', () {
      final json = {
        'id': 1,
        'pergunta': 'P?',
        'resposta': 'R',
        'proxima_revisao': '2026-10-13',
        'repeticoes': 0,
      };
      final comNivel = Flashcard.fromJson({...json, 'dificuldade': 'dificil'});
      expect(comNivel.dificuldade, Dificuldade.dificil);
      expect(comNivel.toJson()['dificuldade'], 'dificil');

      final antigo = Flashcard.fromJson({...json, 'dificuldade': null});
      expect(antigo.dificuldade, isNull);
      expect(antigo.toJson().containsKey('dificuldade'), isFalse);
    });

    test('resposta do /gerar (sem repeticoes) assume 0', () {
      final card = Flashcard.fromJson({
        'id': 1,
        'pergunta': 'P?',
        'resposta': 'R',
        'proxima_revisao': '2026-10-13',
      });
      expect(card.repeticoes, 0);
    });

    test('pendenteEm inclui hoje e atrasados, não os futuros', () {
      Flashcard comData(String data) => Flashcard.fromJson({
        'id': 1,
        'pergunta': 'P',
        'resposta': 'R',
        'proxima_revisao': data,
      });
      const hoje = DataCalendario(2026, 10, 13);

      expect(comData('2026-10-12').pendenteEm(hoje), isTrue);
      expect(comData('2026-10-13').pendenteEm(hoje), isTrue);
      expect(comData('2026-10-14').pendenteEm(hoje), isFalse);
    });
  });

  test('CartaoRevisao.fromJson / toJson', () {
    final json = {'id': 3, 'pergunta': 'P', 'resposta': 'R', 'id_assunto': 5};
    final cartao = CartaoRevisao.fromJson(json);
    expect(cartao.idAssunto, 5);
    expect(cartao.toJson(), json);
  });

  test('ResultadoRevisao aceita fator_facilidade inteiro ou decimal', () {
    final decimal = ResultadoRevisao.fromJson({
      'id': 12,
      'repeticoes': 1,
      'intervalo_dias': 1,
      'fator_facilidade': 2.6,
      'proxima_revisao': '2026-10-14',
    });
    final inteiro = ResultadoRevisao.fromJson({
      'id': 12,
      'repeticoes': 0,
      'intervalo_dias': 1,
      'fator_facilidade': 3,
      'proxima_revisao': '2026-10-14',
    });

    expect(decimal.fatorFacilidade, 2.6);
    expect(inteiro.fatorFacilidade, 3.0);
    expect(decimal.proximaRevisao, const DataCalendario(2026, 10, 14));
  });

  test('QualidadeRevisao usa os valores SM-2 combinados (0, 3, 4, 5)', () {
    expect(QualidadeRevisao.values.map((q) => q.valor), [0, 3, 4, 5]);
    expect(QualidadeRevisao.naoLembrei.lembrou, isFalse);
    expect(QualidadeRevisao.dificil.lembrou, isTrue);
  });
}
