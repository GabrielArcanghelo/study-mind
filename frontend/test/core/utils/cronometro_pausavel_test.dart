import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/utils/cronometro_pausavel.dart';

/// Relógio falso: o teste avança o tempo à mão.
class _Relogio {
  DateTime agora = DateTime.utc(2026, 10, 28, 12);
  void passar(int segundos) => agora = agora.add(Duration(seconds: segundos));
}

void main() {
  late _Relogio relogio;
  late CronometroPausavel cronometro;

  setUp(() {
    relogio = _Relogio();
    cronometro = CronometroPausavel(relogio: () => relogio.agora);
  });

  test('sem marca não há tempo', () {
    cronometro.focar(1);
    relogio.passar(20);
    expect(cronometro.segundosAteMarca(1), isNull);
  });

  test('conta só o tempo em foco, até a marca', () {
    cronometro.focar(1);
    relogio.passar(12);
    cronometro.marcar(1);
    expect(cronometro.segundosAteMarca(1), 12);
  });

  test('só uma questão conta por vez', () {
    cronometro.focar(1);
    relogio.passar(10);
    cronometro.focar(2);
    relogio.passar(7);
    cronometro.marcar(2);
    cronometro.marcar(1); // volta à 1 e escolhe na hora
    expect(cronometro.segundosAteMarca(1), 10);
    expect(cronometro.segundosAteMarca(2), 7);
  });

  test('reler depois da escolha, sem trocar, não soma', () {
    cronometro.focar(1);
    relogio.passar(15);
    cronometro.marcar(1);
    relogio.passar(40); // continua lendo a mesma questão
    cronometro.focar(2);
    relogio.passar(5);
    cronometro.focar(1); // volta para reler
    relogio.passar(30);
    cronometro.focar(2);
    expect(cronometro.segundosAteMarca(1), 15);
  });

  test('voltar e trocar a resposta soma o tempo até a nova escolha', () {
    cronometro.focar(1);
    relogio.passar(15);
    cronometro.marcar(1);
    relogio.passar(5); // ainda em foco depois de escolher: entra se trocar
    cronometro.focar(2);
    relogio.passar(60); // na questão 2: não entra na 1
    cronometro.focar(1);
    relogio.passar(10);
    cronometro.marcar(1); // troca a alternativa
    expect(cronometro.segundosAteMarca(1), 30);
  });

  test('escolher numa questão fora de foco a põe em foco', () {
    cronometro.focar(1);
    relogio.passar(8);
    cronometro.marcar(2); // tocou na 2 sem a lista ter mudado o foco
    relogio.passar(4);
    cronometro.marcar(2);
    expect(cronometro.segundosAteMarca(2), 4);
  });

  test('pausado não conta', () {
    cronometro.focar(1);
    relogio.passar(10);
    cronometro.pausar();
    relogio.passar(300); // app em segundo plano
    cronometro.retomar();
    relogio.passar(5);
    cronometro.marcar(1);
    expect(cronometro.segundosAteMarca(1), 15);
  });

  test('trocar o foco durante a pausa não conta até retomar', () {
    cronometro.pausar();
    cronometro.focar(1);
    relogio.passar(50);
    cronometro.retomar();
    relogio.passar(3);
    cronometro.marcar(1);
    expect(cronometro.segundosAteMarca(1), 3);
  });

  test('teto de 10 minutos', () {
    cronometro.focar(1);
    relogio.passar(900);
    cronometro.marcar(1);
    expect(cronometro.segundosAteMarca(1), 600);
  });

  test('zerar apaga os tempos e mantém a pausa', () {
    cronometro.focar(1);
    relogio.passar(10);
    cronometro.marcar(1);
    cronometro.pausar();
    cronometro.zerar();
    expect(cronometro.segundosAteMarca(1), isNull);

    cronometro.focar(1);
    relogio.passar(20); // ainda pausado
    cronometro.retomar();
    relogio.passar(2);
    cronometro.marcar(1);
    expect(cronometro.segundosAteMarca(1), 2);
  });
}
