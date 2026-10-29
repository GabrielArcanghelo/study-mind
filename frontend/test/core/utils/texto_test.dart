import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/utils/texto.dart';

void main() {
  group('Texto.chaveDeComparacao (igual à normalizar_nome do back-end)', () {
    test('ignora maiúsculas, acentos e espaços nas pontas', () {
      expect(
        Texto.chaveDeComparacao('  Frações  '),
        Texto.chaveDeComparacao('fracoes'),
      );
      expect(Texto.chaveDeComparacao('ÁGUA E Ônibus'), 'agua e onibus');
    });

    test('junta espaços repetidos no meio', () {
      expect(
        Texto.chaveDeComparacao('Revolução   Francesa'),
        'revolucao francesa',
      );
    });

    test('nomes diferentes continuam diferentes', () {
      expect(
        Texto.chaveDeComparacao('Frações'),
        isNot(Texto.chaveDeComparacao('Funções')),
      );
    });
  });
}
