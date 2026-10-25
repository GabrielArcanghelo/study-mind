import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:study_mind/core/utils/datas.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('formatarDiaPorExtenso', () {
    test('usa o dia do aluno (UTC-3) e a primeira palavra do dia', () {
      // 23/10/2026 é sexta; 02:00 UTC ainda é quinta em UTC-3.
      expect(
        Datas.formatarDiaPorExtenso(DateTime.utc(2026, 10, 23, 12)),
        'Sexta, 23 de outubro',
      );
      expect(
        Datas.formatarDiaPorExtenso(DateTime.utc(2026, 10, 23, 2)),
        'Quinta, 22 de outubro',
      );
    });
  });

  group('lerDaApi', () {
    test('interpreta o sufixo Z como UTC', () {
      final data = Datas.lerDaApi('2026-10-13T14:30:00.123456Z')!;
      expect(data.isUtc, isTrue);
      expect(data.hour, 14);
      expect(data.microsecond, 456);
    });

    test('devolve null para valor ausente', () {
      expect(Datas.lerDaApi(null), isNull);
    });
  });

  group('paraAluno (UTC-3 fixo)', () {
    test('subtrai 3 horas', () {
      final aluno = Datas.paraAluno(DateTime.utc(2026, 10, 13, 14, 30));
      expect(aluno.hour, 11);
      expect(aluno.minute, 30);
      expect(aluno.day, 13);
    });

    test('vira o dia quando passa da meia-noite UTC', () {
      final aluno = Datas.paraAluno(DateTime.utc(2026, 10, 14, 1, 0));
      expect(aluno.day, 13);
      expect(aluno.hour, 22);
    });
  });

  group('formatação', () {
    test('formatarDataHora usa o relógio do aluno', () {
      final texto = Datas.formatarDataHora(DateTime.utc(2026, 10, 14, 1, 5));
      expect(texto, '13/10/2026 às 22:05');
    });

    test('formatarData', () {
      expect(Datas.formatarData(DateTime.utc(2026, 1, 1, 2)), '31/12/2025');
    });
  });

  group('instanteDoAluno + paraApi (envio de horários agendados)', () {
    test(
      '23h30 de Brasília ainda é o mesmo dia, mas 02h30 UTC do seguinte',
      () {
        final instante = Datas.instanteDoAluno(
          const DataCalendario(2026, 10, 13),
          23,
          30,
        );
        expect(instante.isUtc, isTrue);
        expect(Datas.paraApi(instante), '2026-10-14T02:30:00Z');
        // Ida e volta: exibe exatamente o que o aluno escolheu.
        expect(Datas.formatarDataHora(instante), '13/10/2026 às 23:30');
        expect(
          DataCalendario.doInstante(instante),
          const DataCalendario(2026, 10, 13),
        );
      },
    );

    test('00h30 de Brasília é 03h30 UTC do mesmo dia', () {
      final instante = Datas.instanteDoAluno(
        const DataCalendario(2026, 10, 14),
        0,
        30,
      );
      expect(Datas.paraApi(instante), '2026-10-14T03:30:00Z');
      expect(Datas.formatarHora(instante), '00:30');
    });

    test('virada de ano', () {
      final instante = Datas.instanteDoAluno(
        const DataCalendario(2026, 12, 31),
        23,
        30,
      );
      expect(Datas.paraApi(instante), '2027-01-01T02:30:00Z');
      expect(Datas.formatarData(instante), '31/12/2026');
    });

    test('paraApi não envia milissegundos e converte para UTC', () {
      final comMilis = DateTime.utc(2026, 10, 13, 14, 5, 9, 123, 456);
      expect(Datas.paraApi(comMilis), '2026-10-13T14:05:09Z');
      expect(
        Datas.paraApi(DateTime.parse('2026-10-13T11:05:09-03:00')),
        '2026-10-13T14:05:09Z',
      );
    });

    test('lerDaApi(paraApi(x)) devolve o mesmo instante', () {
      final instante = DateTime.utc(2026, 10, 14, 2, 30);
      expect(Datas.lerDaApi(Datas.paraApi(instante)), instante);
    });
  });

  group('DataCalendario (data sem fuso)', () {
    test('doInstante perto da meia-noite do aluno', () {
      expect(
        DataCalendario.doInstante(DateTime.utc(2026, 10, 14, 2, 59)),
        const DataCalendario(2026, 10, 13),
      );
      expect(
        DataCalendario.doInstante(DateTime.utc(2026, 10, 14, 3)),
        const DataCalendario(2026, 10, 14),
      );
    });

    test('inicioNoAluno é 03h00 UTC', () {
      expect(
        const DataCalendario(2026, 10, 14).inicioNoAluno(),
        DateTime.utc(2026, 10, 14, 3),
      );
    });

    test('somarDias atravessa meses e anos', () {
      expect(
        const DataCalendario(2026, 12, 31).somarDias(1),
        const DataCalendario(2027, 1, 1),
      );
      expect(
        const DataCalendario(2026, 3, 1).somarDias(-1),
        const DataCalendario(2026, 2, 28),
      );
    });

    test('formatarComDiaDaSemana', () {
      expect(
        const DataCalendario(2026, 10, 14).formatarComDiaDaSemana(),
        'qua., 14/10',
      );
    });

    test('daApi lê AAAA-MM-DD sem aplicar fuso nenhum', () {
      final data = DataCalendario.daApi('2026-10-14');
      expect((data.ano, data.mes, data.dia), (2026, 10, 14));
      // Não volta para 13/10, como aconteceria tratando como instante UTC.
      expect(data.formatar(), '14/10/2026');
      expect(data.paraApi(), '2026-10-14');
    });

    test('daApi recusa formatos e datas inválidas', () {
      for (final valor in [
        '2026-10-14T00:00:00Z',
        '14/10/2026',
        '2026-2-3',
        '2026-02-30',
        '2026-13-01',
        '',
      ]) {
        expect(
          () => DataCalendario.daApi(valor),
          throwsFormatException,
          reason: valor,
        );
      }
    });

    test('hojeDoAluno usa UTC-3: 01:00 UTC ainda é o dia anterior', () {
      final hoje = DataCalendario.hojeDoAluno(DateTime.utc(2026, 10, 14, 1));
      expect(hoje, const DataCalendario(2026, 10, 13));
    });

    test('hojeDoAluno vira o dia às 03:00 UTC (meia-noite do aluno)', () {
      final hoje = DataCalendario.hojeDoAluno(DateTime.utc(2026, 10, 14, 3));
      expect(hoje, const DataCalendario(2026, 10, 14));
    });

    test('comparação e igualdade', () {
      const antes = DataCalendario(2026, 10, 13);
      const depois = DataCalendario(2026, 10, 14);
      expect(depois.depoisDe(antes), isTrue);
      expect(antes.depoisDe(depois), isFalse);
      expect(antes.depoisDe(const DataCalendario(2026, 10, 13)), isFalse);
      expect(antes.compareTo(depois), lessThan(0));
      expect(DataCalendario.daApi('2026-10-13'), antes);
      expect(antes.hashCode, const DataCalendario(2026, 10, 13).hashCode);
    });
  });
}
