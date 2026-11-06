import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/utils/banca.dart';

void main() {
  group('EstiloBanca.paraApi', () {
    test('genérico não envia nada', () {
      expect(EstiloBanca.generico.ehGenerico, isTrue);
      expect(EstiloBanca.generico.paraApi(), isEmpty);
    });

    test('banca conhecida envia só o nome', () {
      expect(const EstiloBanca(banca: 'FGV').paraApi(), {'banca': 'FGV'});
    });

    test('outra banca envia o nome e o formato', () {
      const estilo = EstiloBanca(
        banca: 'IBFC',
        formato: FormatoAlternativas.certoErrado,
      );
      expect(estilo.paraApi(), {
        'banca': 'IBFC',
        'formato_alternativas': 'certo_errado',
      });
    });
  });

  test('opções do seletor seguem as bancas conhecidas do back-end', () {
    expect(OpcaoBanca.cebraspe.formato, FormatoAlternativas.certoErrado);
    expect(OpcaoBanca.inep.nomeApi, 'INEP (ENEM)');
    expect(OpcaoBanca.nenhuma.nomeApi, isNull);
    expect(OpcaoBanca.outra.nomeApi, isNull);
  });

  group('letraDaAlternativa', () {
    test('A, B, C... nas questões de múltipla escolha', () {
      const alternativas = ['x', 'y', 'z', 'w', 'v'];
      expect(
        [for (var i = 0; i < 5; i++) letraDaAlternativa(alternativas, i)],
        ['A', 'B', 'C', 'D', 'E'],
      );
    });

    test('C e E no Certo/Errado', () {
      expect(letraDaAlternativa(alternativasCertoErrado, 0), 'C');
      expect(letraDaAlternativa(alternativasCertoErrado, 1), 'E');
    });

    test('duas alternativas quaisquer continuam A e B', () {
      expect(letraDaAlternativa(['Sim', 'Não'], 1), 'B');
    });
  });
}
