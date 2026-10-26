import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/utils/datas.dart';
import 'package:study_mind/features/metas/data/models/metas.dart';

Map<String, dynamic> _metasJson() => {
  'diaria': {'meta_minutos': 60, 'minutos_estudados': 72, 'percentual': 120.0},
  'semanal': {
    'meta_minutos': null,
    'minutos_estudados': 72,
    'percentual': null,
  },
  'inicio_semana': '2026-10-12',
};

void main() {
  test('fromJson lê as duas metas e toJson devolve o mesmo formato', () {
    final json = _metasJson();
    final metas = ProgressoMetas.fromJson(json);

    expect(metas.diaria.metaMinutos, 60);
    expect(metas.diaria.percentual, 120.0);
    expect(metas.semanal.definida, isFalse);
    expect(metas.semanal.percentual, isNull);
    expect(metas.semanal.minutosEstudados, 72);
    expect(metas.inicioSemana, const DataCalendario(2026, 10, 12));
    expect(metas.temAlguma, isTrue);
    expect(metas.toJson(), json);
  });

  test('percentual inteiro (ex.: 50) vira double', () {
    final meta = ProgressoMeta.fromJson({
      'meta_minutos': 60,
      'minutos_estudados': 30,
      'percentual': 50,
    });
    expect(meta.percentual, 50.0);
  });

  test('fimSemana é o domingo, mesmo virando o mês', () {
    final metas = ProgressoMetas.fromJson({
      ..._metasJson(),
      'inicio_semana': '2026-10-26',
    });
    expect(metas.fimSemana, const DataCalendario(2026, 11, 1));
  });

  group('faltam e cumprida', () {
    test('abaixo da meta: faltam os minutos restantes', () {
      const meta = ProgressoMeta(metaMinutos: 60, minutosEstudados: 45);
      expect(meta.faltam, 15);
      expect(meta.cumprida, isFalse);
    });

    test('igual ou acima da meta: cumprida e faltam 0', () {
      const exata = ProgressoMeta(metaMinutos: 60, minutosEstudados: 60);
      const acima = ProgressoMeta(metaMinutos: 60, minutosEstudados: 72);
      expect((exata.cumprida, exata.faltam), (true, 0));
      expect((acima.cumprida, acima.faltam), (true, 0));
    });

    test('sem meta: nunca cumprida', () {
      const meta = ProgressoMeta(minutosEstudados: 30);
      expect((meta.cumprida, meta.faltam), (false, 0));
    });
  });

  test('sem nenhuma meta, temAlguma é falso', () {
    final metas = ProgressoMetas.fromJson({
      ..._metasJson(),
      'diaria': {
        'meta_minutos': null,
        'minutos_estudados': 0,
        'percentual': null,
      },
    });
    expect(metas.temAlguma, isFalse);
  });
}
