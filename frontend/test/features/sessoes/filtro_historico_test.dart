import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/utils/datas.dart';
import 'package:study_mind/features/sessoes/data/models/filtro_historico.dart';
import 'package:study_mind/features/sessoes/data/models/sessao.dart';

void main() {
  const hoje = DataCalendario(2026, 10, 14);

  group('FiltroHistorico.daQuery', () {
    test('URL sem filtros usa "últimos 30 dias"', () {
      final filtro = FiltroHistorico.daQuery(const {});

      expect(filtro.periodo, PeriodoHistorico.ultimos30Dias);
      expect(filtro.materiaId, isNull);
      expect(filtro.status, isNull);
      expect(filtro.temFiltrosAtivos, isFalse);
    });

    test('lê matéria, status e atalho de período', () {
      final filtro = FiltroHistorico.daQuery(const {
        'materia': '3',
        'status': 'concluida',
        'periodo': '7d',
      });

      expect(filtro.materiaId, 3);
      expect(filtro.status, StatusSessao.concluida);
      expect(filtro.periodo, PeriodoHistorico.ultimos7Dias);
      expect(filtro.temFiltrosAtivos, isTrue);
    });

    test('período personalizado lê as duas datas', () {
      final filtro = FiltroHistorico.daQuery(const {
        'periodo': 'custom',
        'de': '2026-10-01',
        'ate': '2026-10-10',
      });

      expect(filtro.periodo, PeriodoHistorico.personalizado);
      expect(filtro.de, const DataCalendario(2026, 10, 1));
      expect(filtro.ate, const DataCalendario(2026, 10, 10));
    });

    test('valores inválidos voltam ao padrão', () {
      final casos = <Map<String, String>>[
        {'materia': 'x', 'status': 'pendente', 'periodo': 'ontem'},
        {'periodo': 'custom'},
        {'periodo': 'custom', 'de': '2026-10-10'},
        {'periodo': 'custom', 'de': '2026-13-40', 'ate': '2026-10-10'},
        {'periodo': 'custom', 'de': '2026-10-10', 'ate': '2026-10-01'},
        {'materia': '0'},
      ];

      for (final query in casos) {
        final filtro = FiltroHistorico.daQuery(query);
        expect(
          filtro.periodo,
          PeriodoHistorico.ultimos30Dias,
          reason: '$query',
        );
        expect(filtro.materiaId, isNull, reason: '$query');
        expect(filtro.status, isNull, reason: '$query');
      }
    });
  });

  group('FiltroHistorico.paraQuery', () {
    test('o padrão não vai para a URL', () {
      expect(const FiltroHistorico().paraQuery(), isEmpty);
    });

    test('ida e volta preservam o filtro', () {
      final filtros = [
        const FiltroHistorico(materiaId: 4, status: StatusSessao.perdida),
        const FiltroHistorico(periodo: PeriodoHistorico.esteMes),
        FiltroHistorico.personalizado(
          materiaId: 2,
          status: StatusSessao.cancelada,
          de: const DataCalendario(2026, 9, 28),
          ate: const DataCalendario(2026, 10, 3),
        ),
      ];

      for (final filtro in filtros) {
        expect(FiltroHistorico.daQuery(filtro.paraQuery()), filtro);
      }
    });

    test('atalhos ficam relativos (sem datas na URL)', () {
      final query = const FiltroHistorico(
        periodo: PeriodoHistorico.ultimos7Dias,
      ).paraQuery();

      expect(query, {'periodo': '7d'});
    });
  });

  group('FiltroHistorico.intervalo (dias do aluno, inclusivos)', () {
    test('últimos 7 dias incluem hoje', () {
      final dias = const FiltroHistorico(periodo: PeriodoHistorico.ultimos7Dias)
          .intervalo(hoje);

      expect(dias.de, const DataCalendario(2026, 10, 8));
      expect(dias.ate, hoje);
    });

    test('últimos 30 dias atravessam o mês', () {
      final dias = const FiltroHistorico().intervalo(hoje);

      expect(dias.de, const DataCalendario(2026, 9, 15));
      expect(dias.ate, hoje);
    });

    test('este mês começa no dia 1', () {
      final dias = const FiltroHistorico(periodo: PeriodoHistorico.esteMes)
          .intervalo(hoje);

      expect(dias.de, const DataCalendario(2026, 10, 1));
      expect(dias.ate, hoje);
    });

    test('virada de ano', () {
      final dias = const FiltroHistorico(periodo: PeriodoHistorico.ultimos7Dias)
          .intervalo(const DataCalendario(2027, 1, 3));

      expect(dias.de, const DataCalendario(2026, 12, 28));
    });
  });

  group('FiltroHistorico.paraApi (instantes UTC)', () {
    test('de é 00h UTC-3 do primeiro dia e ate é exclusivo (dia seguinte)', () {
      final instantes = FiltroHistorico.personalizado(
        de: const DataCalendario(2026, 10, 13),
        ate: const DataCalendario(2026, 10, 14),
      ).paraApi(hoje);

      // 00h de Brasília = 03h UTC.
      expect(instantes.de, DateTime.utc(2026, 10, 13, 3));
      expect(instantes.ate, DateTime.utc(2026, 10, 15, 3));
      expect(Datas.paraApi(instantes.de), '2026-10-13T03:00:00Z');
    });

    test('dia único: de e ate cobrem exatamente 24 h', () {
      final instantes = FiltroHistorico.personalizado(
        de: hoje,
        ate: hoje,
      ).paraApi(hoje);

      expect(instantes.ate.difference(instantes.de), const Duration(hours: 24));
    });
  });

  test('igualdade por valor (serve de argumento de family)', () {
    expect(
      const FiltroHistorico(materiaId: 1, status: StatusSessao.concluida),
      const FiltroHistorico(materiaId: 1, status: StatusSessao.concluida),
    );
    expect(
      const FiltroHistorico(materiaId: 1).hashCode,
      const FiltroHistorico(materiaId: 1).hashCode,
    );
    expect(
      const FiltroHistorico(materiaId: 1),
      isNot(const FiltroHistorico(materiaId: 2)),
    );
  });

  test('copiarCom troca e limpa matéria e status', () {
    const filtro = FiltroHistorico(materiaId: 1, status: StatusSessao.perdida);

    expect(filtro.copiarCom(materiaId: 5).materiaId, 5);
    expect(filtro.copiarCom(semMateria: true).materiaId, isNull);
    expect(filtro.copiarCom(semStatus: true).status, isNull);
    expect(filtro.copiarCom(materiaId: 5).status, StatusSessao.perdida);
  });
}
