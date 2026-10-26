import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:study_mind/core/utils/datas.dart';
import 'package:study_mind/features/sessoes/data/models/sessao.dart';
import 'package:study_mind/features/sessoes/data/regras_sessao.dart';

/// Sessão das 14h às 15h de Brasília (17h–18h UTC) em 13/10/2026.
Sessao sessao({
  int id = 1,
  StatusSessao status = StatusSessao.pendente,
  DateTime? inicio,
  Duration duracao = const Duration(hours: 1),
  DateTime? iniciadaEm,
  DateTime? concluidaEm,
  bool imediata = false,
}) {
  final inicioPrevisto = inicio ?? DateTime.utc(2026, 10, 13, 17);
  return Sessao(
    id: id,
    titulo: 'Sessão $id',
    tipo: TipoSessao.livre,
    inicioPrevisto: inicioPrevisto,
    fimPrevisto: inicioPrevisto.add(duracao),
    duracao: duracao,
    status: status,
    imediata: imediata,
    iniciadaEm: iniciadaEm,
    concluidaEm: concluidaEm,
  );
}

/// Horário de Brasília em 13/10/2026, como instante UTC.
DateTime brasilia(int hora, [int minuto = 0, int segundo = 0]) =>
    DateTime.utc(2026, 10, 13, hora + 3, minuto, segundo);

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('tempoRestante (sempre a partir de iniciada_em)', () {
    test('início atrasado conta a duração completa', () {
      // Agendada 14h–15h, iniciada às 14h30.
      final emAndamento = sessao(
        status: StatusSessao.emAndamento,
        iniciadaEm: brasilia(14, 30),
      );
      expect(
        tempoRestante(emAndamento, brasilia(15)),
        const Duration(minutes: 30),
      );
      expect(tempoRestante(emAndamento, brasilia(15, 30)), Duration.zero);
    });

    test('mesmo valor para qualquer "agora": não há contador local', () {
      final emAndamento = sessao(
        status: StatusSessao.emAndamento,
        iniciadaEm: brasilia(14),
      );
      expect(
        tempoRestante(emAndamento, brasilia(14, 25, 10)),
        const Duration(minutes: 34, seconds: 50),
      );
    });

    test('nunca negativo nem maior que a duração', () {
      final emAndamento = sessao(
        status: StatusSessao.emAndamento,
        iniciadaEm: brasilia(14),
      );
      expect(tempoRestante(emAndamento, brasilia(20)), Duration.zero);
      // Relógio do aparelho atrasado em relação ao servidor.
      expect(
        tempoRestante(emAndamento, brasilia(13, 50)),
        const Duration(hours: 1),
      );
    });

    test('sessão não iniciada mostra a duração inteira', () {
      expect(
        tempoRestante(sessao(), brasilia(14, 30)),
        const Duration(hours: 1),
      );
    });
  });

  test('tempoEstudado', () {
    expect(tempoEstudado(sessao()), isNull);
    expect(
      tempoEstudado(
        sessao(
          status: StatusSessao.concluida,
          iniciadaEm: brasilia(14, 10),
          concluidaEm: brasilia(14, 55),
        ),
      ),
      const Duration(minutes: 45),
    );
  });

  group('situacaoDe (fronteiras)', () {
    final pendente = sessao();

    test('pendente conforme o relógio', () {
      expect(situacaoDe(pendente, brasilia(13, 59)), SituacaoSessao.agendada);
      expect(situacaoDe(pendente, brasilia(14)), SituacaoSessao.horaDeComecar);
      expect(
        situacaoDe(pendente, brasilia(14, 4, 59)),
        SituacaoSessao.horaDeComecar,
      );
      expect(situacaoDe(pendente, brasilia(14, 5)), SituacaoSessao.atrasada);
      expect(situacaoDe(pendente, brasilia(14, 59)), SituacaoSessao.atrasada);
      // Fim previsto: vencida, mesmo antes de o job marcar como perdida.
      expect(situacaoDe(pendente, brasilia(15)), SituacaoSessao.perdida);
    });

    test('em andamento e tempo esgotado', () {
      final emAndamento = sessao(
        status: StatusSessao.emAndamento,
        iniciadaEm: brasilia(14, 30),
      );
      expect(
        situacaoDe(emAndamento, brasilia(15, 29)),
        SituacaoSessao.emAndamento,
      );
      expect(
        situacaoDe(emAndamento, brasilia(15, 30)),
        SituacaoSessao.tempoEsgotado,
      );
    });

    test('status finais não dependem do relógio', () {
      for (final (status, esperado) in [
        (StatusSessao.concluida, SituacaoSessao.concluida),
        (StatusSessao.perdida, SituacaoSessao.perdida),
        (StatusSessao.cancelada, SituacaoSessao.cancelada),
      ]) {
        expect(situacaoDe(sessao(status: status), brasilia(10)), esperado);
      }
    });
  });

  group('ações permitidas', () {
    test('iniciar: só pendente que não venceu', () {
      expect(podeIniciar(sessao(), brasilia(13)), isTrue);
      expect(podeIniciar(sessao(), brasilia(14, 50)), isTrue);
      expect(podeIniciar(sessao(), brasilia(15)), isFalse);
      expect(
        podeIniciar(sessao(status: StatusSessao.emAndamento), brasilia(14)),
        isFalse,
      );
    });

    test('concluir: só em andamento', () {
      expect(podeConcluir(sessao(status: StatusSessao.emAndamento)), isTrue);
      expect(podeConcluir(sessao()), isFalse);
    });

    test('cancelar em andamento depende da correção do back-end', () {
      final emAndamento = sessao(
        status: StatusSessao.emAndamento,
        iniciadaEm: brasilia(14),
      );
      expect(podeCancelar(sessao(), brasilia(14)), isTrue);
      expect(podeCancelar(sessao(), brasilia(15)), isFalse);
      expect(
        podeCancelar(emAndamento, brasilia(14, 10), emAndamentoPermitido: true),
        isTrue,
      );
      expect(
        podeCancelar(
          emAndamento,
          brasilia(14, 10),
          emAndamentoPermitido: false,
        ),
        isFalse,
      );
    });
  });

  group('organização da agenda', () {
    test('sessão às 23h30 de Brasília fica no dia do aluno, não no UTC', () {
      final noite = sessao(
        id: 1,
        inicio: Datas.instanteDoAluno(
          const DataCalendario(2026, 10, 13),
          23,
          30,
        ),
      );
      final madrugada = sessao(
        id: 2,
        inicio: Datas.instanteDoAluno(
          const DataCalendario(2026, 10, 14),
          0,
          30,
        ),
      );

      final grupos = agruparPorDia([madrugada, noite]);

      expect(grupos.keys, [
        const DataCalendario(2026, 10, 13),
        const DataCalendario(2026, 10, 14),
      ]);
      expect(grupos[const DataCalendario(2026, 10, 13)]!.single.id, 1);
    });

    test('separa em andamento e próximas; o resto é histórico', () {
      final agora = brasilia(14, 30);
      final emAndamento = sessao(
        id: 1,
        status: StatusSessao.emAndamento,
        iniciadaEm: brasilia(14),
      );
      final atrasada = sessao(id: 2, inicio: brasilia(14, 15));
      final amanha = sessao(
        id: 3,
        inicio: brasilia(14).add(const Duration(days: 1)),
      );
      final vencida = sessao(id: 4, inicio: brasilia(9));
      final concluida = sessao(
        id: 5,
        status: StatusSessao.concluida,
        inicio: brasilia(10),
      );

      final agenda = organizarAgenda([
        emAndamento,
        atrasada,
        amanha,
        vencida,
        concluida,
      ], agora);

      expect(agenda.emAndamento.map((s) => s.id), [1]);
      expect(agenda.proximas.values.expand((s) => s).map((s) => s.id), [2, 3]);
    });

    test('vencida e concluída não aparecem na aba Próximas', () {
      final agenda = organizarAgenda([
        sessao(id: 4, inicio: brasilia(9)),
        sessao(id: 5, status: StatusSessao.concluida, inicio: brasilia(10)),
        sessao(id: 6, status: StatusSessao.cancelada, inicio: brasilia(11)),
      ], brasilia(14, 30));

      expect(agenda.emAndamento, isEmpty);
      expect(agenda.proximas, isEmpty);
    });

    test('rotuloDoDia', () {
      const hoje = DataCalendario(2026, 10, 13);
      expect(rotuloDoDia(hoje, hoje), 'Hoje');
      expect(rotuloDoDia(const DataCalendario(2026, 10, 14), hoje), 'Amanhã');
      expect(rotuloDoDia(const DataCalendario(2026, 10, 12), hoje), 'Ontem');
      expect(
        rotuloDoDia(const DataCalendario(2026, 10, 15), hoje),
        'qui., 15/10',
      );
    });
  });

  group('histórico: dataNoHistorico e agruparHistorico', () {
    test(
      'concluída vale pelo dia da conclusão (23h30–00h30 é do dia seguinte)',
      () {
        final atravessaMeiaNoite = sessao(
          status: StatusSessao.concluida,
          inicio: brasilia(23, 30),
          iniciadaEm: brasilia(23, 30),
          concluidaEm: brasilia(24, 30),
        );

        expect(
          dataNoHistorico(atravessaMeiaNoite),
          const DataCalendario(2026, 10, 14),
        );
      },
    );

    test('cancelada e perdida valem pelo horário marcado', () {
      final cancelada = sessao(
        status: StatusSessao.cancelada,
        inicio: brasilia(23, 30),
      );
      final perdida = sessao(status: StatusSessao.perdida, inicio: brasilia(9));

      expect(dataNoHistorico(cancelada), const DataCalendario(2026, 10, 13));
      expect(dataNoHistorico(perdida), const DataCalendario(2026, 10, 13));
    });

    test('agrupa por dia mantendo a ordem do servidor', () {
      final hoje2 = sessao(
        id: 1,
        status: StatusSessao.cancelada,
        inicio: brasilia(18),
      );
      final hoje1 = sessao(
        id: 2,
        status: StatusSessao.perdida,
        inicio: brasilia(9),
      );
      final ontem = sessao(
        id: 3,
        status: StatusSessao.cancelada,
        inicio: brasilia(10).subtract(const Duration(days: 1)),
      );

      final grupos = agruparHistorico([hoje2, hoje1, ontem]);

      expect(grupos.map((g) => g.dia), [
        const DataCalendario(2026, 10, 13),
        const DataCalendario(2026, 10, 12),
      ]);
      expect(grupos.first.sessoes.map((s) => s.id), [1, 2]);
      expect(grupos.last.sessoes.map((s) => s.id), [3]);
    });

    test('lista vazia não gera grupos', () {
      expect(agruparHistorico(const []), isEmpty);
    });
  });

  group('proximaMeiaHora', () {
    test('arredonda para cima até :00 ou :30', () {
      expect(proximaMeiaHora(brasilia(14, 10)), brasilia(14, 30));
      expect(proximaMeiaHora(brasilia(14, 30)), brasilia(15));
      expect(proximaMeiaHora(brasilia(14, 59, 59)), brasilia(15));
    });

    test('23h45 de Brasília vira 00h00 do dia seguinte', () {
      final sugestao = proximaMeiaHora(brasilia(23, 45));
      expect(
        DataCalendario.doInstante(sugestao),
        const DataCalendario(2026, 10, 14),
      );
      expect(Datas.formatarHora(sugestao), '00:00');
    });
  });

  test('formatação de tempos', () {
    expect(formatarCronometro(const Duration(minutes: 25)), '25:00');
    expect(formatarCronometro(const Duration(seconds: 9)), '0:09');
    expect(
      formatarCronometro(const Duration(hours: 1, minutes: 5, seconds: 9)),
      '1:05:09',
    );
    expect(formatarDuracao(const Duration(minutes: 45)), '45 min');
    expect(formatarDuracao(const Duration(hours: 1)), '1 h');
    expect(formatarDuracao(const Duration(minutes: 90)), '1 h 30 min');
  });

  group('sessão imediata (cronômetro progressivo, teto de 4 h)', () {
    // "Estudar agora" às 14h de Brasília: teto às 18h.
    final imediata = sessao(
      status: StatusSessao.emAndamento,
      inicio: brasilia(14),
      duracao: const Duration(hours: 4),
      iniciadaEm: brasilia(14),
      imediata: true,
    );

    test('tempoDecorrido conta a partir de iniciada_em e para no teto', () {
      expect(
        tempoDecorrido(imediata, brasilia(15, 20, 5)),
        const Duration(hours: 1, minutes: 20, seconds: 5),
      );
      expect(tempoDecorrido(imediata, brasilia(18)), const Duration(hours: 4));
      expect(tempoDecorrido(imediata, brasilia(23)), const Duration(hours: 4));
    });

    test('relógio do aparelho atrasado não gera tempo negativo', () {
      expect(tempoDecorrido(imediata, brasilia(13, 50)), Duration.zero);
      expect(tempoAberta(imediata, brasilia(13, 50)), Duration.zero);
    });

    test('tempoAberta não tem teto', () {
      expect(
        tempoAberta(imediata, brasilia(14).add(const Duration(days: 2))),
        const Duration(days: 2),
      );
    });

    test('pertoDoTeto: só nos últimos 30 min antes do limite', () {
      expect(pertoDoTeto(imediata, brasilia(17, 29, 59)), isFalse);
      expect(pertoDoTeto(imediata, brasilia(17, 30)), isTrue);
      expect(pertoDoTeto(imediata, brasilia(17, 59, 59)), isTrue);
      expect(pertoDoTeto(imediata, brasilia(18)), isFalse);
    });

    test('agendada nunca fica "perto do teto"', () {
      final agendada = sessao(
        status: StatusSessao.emAndamento,
        iniciadaEm: brasilia(14),
      );
      expect(pertoDoTeto(agendada, brasilia(14, 45)), isFalse);
      expect(tetoAtingido(agendada, brasilia(16)), isFalse);
    });

    test('situacaoDe: em andamento até o teto, depois limite atingido', () {
      expect(
        situacaoDe(imediata, brasilia(17, 59)),
        SituacaoSessao.emAndamento,
      );
      expect(situacaoDe(imediata, brasilia(18)), SituacaoSessao.limiteAtingido);
      expect(tetoAtingido(imediata, brasilia(18)), isTrue);
    });

    test('formatarTempoAberta arredonda para baixo', () {
      expect(formatarTempoAberta(const Duration(hours: 5, minutes: 59)), '5 h');
      expect(formatarTempoAberta(const Duration(hours: 30)), '1 dia');
      expect(formatarTempoAberta(const Duration(days: 2, hours: 3)), '2 dias');
    });
  });
}
