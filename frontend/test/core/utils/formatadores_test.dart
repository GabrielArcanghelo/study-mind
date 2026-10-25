import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/utils/formatadores.dart';

void main() {
  test('percentual usa vírgula e no máximo uma casa decimal', () {
    expect(Formatadores.percentual(33.33), '33,3');
    expect(Formatadores.percentual(72.5), '72,5');
  });

  test('percentual inteiro não mostra casa decimal', () {
    expect(Formatadores.percentual(100.0), '100');
    expect(Formatadores.percentual(0), '0');
  });

  test('percentual acima de 100 mostra o valor real', () {
    expect(Formatadores.percentual(120.0), '120');
  });

  test('minutos mostra horas só quando passa de 59 min', () {
    expect(Formatadores.minutos(0), '0 min');
    expect(Formatadores.minutos(45), '45 min');
    expect(Formatadores.minutos(60), '1 h');
    expect(Formatadores.minutos(90), '1 h 30 min');
    expect(Formatadores.minutos(720), '12 h');
  });
}
