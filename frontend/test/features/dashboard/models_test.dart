import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:study_mind/core/utils/datas.dart';
import 'package:study_mind/features/dashboard/data/models/dominio.dart';
import 'package:study_mind/features/dashboard/data/models/sequencia.dart';

Map<String, dynamic> _dashboardJson() => {
  'sequencia': {
    'sequencia_atual': 3,
    'maior_sequencia': 7,
    'ultimo_dia_estudado': '2026-10-13',
    'estudou_hoje': true,
    'em_risco': false,
    'regra': 'meta_diaria',
  },
  'metas': {
    'diaria': {'meta_minutos': 60, 'minutos_estudados': 45, 'percentual': 75.0},
    'semanal': {
      'meta_minutos': null,
      'minutos_estudados': 45,
      'percentual': null,
    },
    'inicio_semana': '2026-10-12',
  },
  'materias': [
    {
      'id': 2,
      'nome': 'Matemática',
      'cor': '#1E88E5',
      'coeficiente_medio': 72.5,
      'assuntos_estudados': 1,
      'total_assuntos': 2,
      'assuntos': [
        {
          'id': 5,
          'nome': 'Frações',
          'coeficiente': 72.5,
          'estudado': true,
          'total_interacoes': 12,
          'interacoes_corretas': 9,
          'ultima_vez_estudado': '2026-10-13T15:04:05.123456Z',
        },
        // Não estudado: o back-end não manda os outros campos.
        {'id': 6, 'nome': 'Equações', 'coeficiente': null, 'estudado': false},
      ],
    },
    {
      'id': 3,
      'nome': 'Física',
      'cor': null,
      'coeficiente_medio': null,
      'assuntos_estudados': 0,
      'total_assuntos': 0,
      'assuntos': [],
    },
  ],
};

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('Dashboard.fromJson', () {
    test('lê sequência e matérias, e toJson devolve o mesmo formato', () {
      final json = _dashboardJson();
      final dashboard = Dashboard.fromJson(json);

      expect(dashboard.sequencia.atual, 3);
      expect(dashboard.materias, hasLength(2));
      expect(dashboard.materia(2)?.nome, 'Matemática');
      expect(dashboard.materia(99), isNull);
      // A precisão de ultima_vez_estudado é conferida no grupo abaixo; aqui
      // basta que o assunto não estudado volte sem os campos opcionais.
      final ida = dashboard.toJson();
      expect(ida['sequencia'], json['sequencia']);
      expect(ida['metas'], json['metas']);
      expect(dashboard.metas.diaria.percentual, 75.0);
      final assuntoNaoEstudado =
          (ida['materias'] as List).first['assuntos'][1]
              as Map<String, dynamic>;
      expect(assuntoNaoEstudado.keys, [
        'id',
        'nome',
        'coeficiente',
        'estudado',
      ]);
    });

    test('matéria sem nada estudado tem coeficiente_medio nulo', () {
      final fisica = Dashboard.fromJson(_dashboardJson()).materia(3)!;
      expect(fisica.coeficienteMedio, isNull);
      expect(fisica.cor, isNull);
      expect(fisica.assuntos, isEmpty);
    });

    test('assunto não estudado tem os campos opcionais nulos', () {
      final equacoes = Dashboard.fromJson(_dashboardJson())
          .materia(2)!
          .assuntos[1];
      expect(equacoes.estudado, isFalse);
      expect(equacoes.coeficiente, isNull);
      expect(equacoes.totalInteracoes, isNull);
      expect(equacoes.interacoesCorretas, isNull);
      expect(equacoes.ultimaVezEstudado, isNull);
    });

    test('coeficiente inteiro (ex.: 100) vira double', () {
      final assunto = DominioAssunto.fromJson({
        'id': 1,
        'nome': 'A',
        'coeficiente': 100,
        'estudado': true,
        'total_interacoes': 1,
        'interacoes_corretas': 1,
        'ultima_vez_estudado': '2026-10-13T15:04:05Z',
      });
      expect(assunto.coeficiente, 100.0);
    });
  });

  group('ultima_vez_estudado com microssegundos', () {
    test('é lido como instante UTC, sem perder precisão', () {
      final assunto = Dashboard.fromJson(_dashboardJson())
          .materia(2)!
          .assuntos
          .first;
      final instante = assunto.ultimaVezEstudado!;

      expect(instante.isUtc, isTrue);
      expect(instante, DateTime.utc(2026, 10, 13, 15, 4, 5, 123, 456));
    });

    test('é exibido em UTC-3 (15:04 UTC → 12:04 do aluno)', () {
      final assunto = Dashboard.fromJson(_dashboardJson())
          .materia(2)!
          .assuntos
          .first;
      final instante = assunto.ultimaVezEstudado!;

      final doAluno = Datas.paraAluno(instante);
      expect((doAluno.day, doAluno.hour, doAluno.minute), (13, 12, 4));
      expect(Datas.formatarDataHora(instante), '13/10/2026 às 12:04');
    });

    test('perto da meia-noite UTC, volta para o dia anterior do aluno', () {
      final assunto = DominioAssunto.fromJson({
        'id': 1,
        'nome': 'A',
        'coeficiente': 50,
        'estudado': true,
        'total_interacoes': 2,
        'interacoes_corretas': 1,
        'ultima_vez_estudado': '2026-10-14T01:30:00.000001Z',
      });
      expect(
        Datas.formatarDataHora(assunto.ultimaVezEstudado!),
        '13/10/2026 às 22:30',
      );
    });
  });

  group('Sequencia', () {
    test('ultimo_dia_estudado é data sem fuso e lê a regra da API', () {
      final sequencia = Dashboard.fromJson(_dashboardJson()).sequencia;
      expect(sequencia.ultimoDiaEstudado, const DataCalendario(2026, 10, 13));
      expect(sequencia.ultimoDiaEstudado!.formatar(), '13/10/2026');
      expect(sequencia.regra, RegraSequencia.metaDiaria);
    });

    test('quem nunca estudou não tem ultimo_dia_estudado e padrão é atividade', () {
      final sequencia = Sequencia.fromJson({
        'sequencia_atual': 0,
        'maior_sequencia': 0,
        'ultimo_dia_estudado': null,
        'estudou_hoje': false,
        'em_risco': false,
      });
      expect(sequencia.ultimoDiaEstudado, isNull);
      expect(sequencia.regra, RegraSequencia.atividade);
      expect(sequencia.toJson()['ultimo_dia_estudado'], isNull);
      expect(sequencia.toJson()['regra'], 'atividade');
    });
  });
}
