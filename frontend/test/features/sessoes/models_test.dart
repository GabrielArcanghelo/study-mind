import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/features/sessoes/data/models/contexto_estudar_agora.dart';
import 'package:study_mind/features/sessoes/data/models/sessao.dart';

import 'json_sessao.dart';

void main() {
  test('fromJson lê todos os campos (datas em UTC, com microssegundos)', () {
    final sessao = Sessao.fromJson(jsonSessao());

    expect(sessao.id, 12);
    expect(sessao.titulo, 'Cálculo — Limites');
    expect(sessao.idAssunto, 7);
    expect(sessao.tipo, TipoSessao.livre);
    expect(sessao.status, StatusSessao.emAndamento);
    expect(sessao.inicioPrevisto, DateTime.utc(2026, 10, 13, 17));
    expect(sessao.fimPrevisto, DateTime.utc(2026, 10, 13, 18));
    expect(sessao.duracao, const Duration(hours: 1));
    expect(sessao.iniciadaEm!.isUtc, isTrue);
    expect(sessao.iniciadaEm!.microsecond, 678);
    expect(sessao.concluidaEm, isNull);
  });

  test('fromJson aceita sessão sem assunto e ainda não iniciada', () {
    final sessao = Sessao.fromJson(
      jsonSessao(status: 'pendente', iniciadaEm: null, idAssunto: null),
    );
    expect(sessao.idAssunto, isNull);
    expect(sessao.iniciadaEm, isNull);
    expect(sessao.status, StatusSessao.pendente);
  });

  test('toJson devolve o formato da API', () {
    final json = jsonSessao(
      status: 'concluida',
      iniciadaEm: '2026-10-13T17:30:00Z',
      concluidaEm: '2026-10-13T18:30:00Z',
    );
    expect(Sessao.fromJson(json).toJson(), json);
  });

  test('status: todos os valores do back-end', () {
    expect(
      [
        'pendente',
        'em_andamento',
        'concluida',
        'perdida',
        'cancelada',
      ].map(StatusSessao.daApi),
      StatusSessao.values,
    );
    expect(StatusSessao.emAndamento.paraApi, 'em_andamento');
    expect(() => StatusSessao.daApi('pausada'), throwsFormatException);
  });

  test('tipo desconhecido ou ausente vira livre', () {
    expect(TipoSessao.daApi('flashcard'), TipoSessao.flashcard);
    expect(TipoSessao.daApi('outro'), TipoSessao.livre);
    expect(TipoSessao.daApi(null), TipoSessao.livre);
  });

  test('imediata: lida do JSON e falsa quando o campo não vem', () {
    expect(Sessao.fromJson(jsonSessao(imediata: true)).imediata, isTrue);
    expect(Sessao.fromJson(jsonSessao()).imediata, isFalse);
    expect(Sessao.fromJson(jsonSessao()..remove('imediata')).imediata, isFalse);
  });

  test('toJson da imediata devolve o formato da API', () {
    final json = jsonSessao(imediata: true, iniciadaEm: '2026-10-13T17:00:00Z');
    expect(Sessao.fromJson(json).toJson(), json);
  });

  group('ContextoEstudarAgora', () {
    test('com sugestão e sessão em andamento', () {
      final json = {
        'id_assunto_sugerido': 7,
        // Sem microssegundos: o toJson do app envia no formato sem fração.
        'sessao_em_andamento': jsonSessao(
          imediata: true,
          iniciadaEm: '2026-10-13T17:30:12Z',
        ),
      };
      final contexto = ContextoEstudarAgora.fromJson(json);

      expect(contexto.idAssuntoSugerido, 7);
      expect(contexto.sessaoEmAndamento!.id, 12);
      expect(contexto.sessaoEmAndamento!.imediata, isTrue);
      expect(contexto.toJson(), json);
    });

    test('primeiro uso: tudo nulo', () {
      final contexto = ContextoEstudarAgora.fromJson(const {
        'id_assunto_sugerido': null,
        'sessao_em_andamento': null,
      });
      expect(contexto.idAssuntoSugerido, isNull);
      expect(contexto.sessaoEmAndamento, isNull);
    });
  });
}
