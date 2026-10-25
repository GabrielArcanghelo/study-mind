import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/features/notificacoes/data/models/notificacao.dart';

void main() {
  group('Notificacao.fromJson', () {
    test('lê todos os campos, com datas em UTC', () {
      final notificacao = Notificacao.fromJson({
        'id': 12,
        'tipo': 'lembrete',
        'titulo': 'Hora de estudar chegando! 📚',
        'corpo': "'Frações' começa em 10 min.",
        'status': 'enviada',
        'id_sessao_estudo': 7,
        'agendado_para': '2026-10-14T15:20:00Z',
        'enviado_em': '2026-10-14T15:20:01Z',
        'lida': true,
        'lida_em': '2026-10-14T15:25:00Z',
      });

      expect(notificacao.id, 12);
      expect(notificacao.tipo, TipoNotificacao.lembrete);
      expect(notificacao.idSessaoEstudo, 7);
      expect(notificacao.agendadoPara, DateTime.utc(2026, 10, 14, 15, 20));
      expect(notificacao.enviadoEm, DateTime.utc(2026, 10, 14, 15, 20, 1));
      expect(notificacao.lida, isTrue);
      expect(notificacao.momento, DateTime.utc(2026, 10, 14, 15, 20));
    });

    test('campos opcionais ausentes ou nulos', () {
      final notificacao = Notificacao.fromJson({
        'id': 1,
        'tipo': 'sequencia_em_risco',
        'titulo': 'Sua sequência está em risco! 🔥',
        'corpo': 'Você está há 5 dias estudando.',
        'status': 'falhou',
        'id_sessao_estudo': null,
        'agendado_para': null,
        'enviado_em': null,
      });

      expect(notificacao.tipo, TipoNotificacao.sequenciaEmRisco);
      expect(notificacao.idSessaoEstudo, isNull);
      expect(notificacao.momento, isNull);
      // Sem o campo "lida" (back-end antigo): conta como não lida.
      expect(notificacao.lida, isFalse);
    });

    test('só com enviado_em, o momento exibido é o envio', () {
      final notificacao = Notificacao.fromJson({
        'id': 1,
        'tipo': 'teste',
        'titulo': 't',
        'corpo': 'c',
        'status': 'enviada',
        'enviado_em': '2026-10-14T15:20:01Z',
      });

      expect(notificacao.momento, DateTime.utc(2026, 10, 14, 15, 20, 1));
    });
  });

  group('TipoNotificacao.daApi', () {
    test('mapeia os tipos conhecidos do back-end', () {
      expect(TipoNotificacao.daApi('lembrete'), TipoNotificacao.lembrete);
      expect(TipoNotificacao.daApi('atrasada'), TipoNotificacao.atrasada);
      expect(TipoNotificacao.daApi('perdida'), TipoNotificacao.perdida);
      expect(
        TipoNotificacao.daApi('sequencia_em_risco'),
        TipoNotificacao.sequenciaEmRisco,
      );
      expect(TipoNotificacao.daApi('teste'), TipoNotificacao.teste);
      expect(TipoNotificacao.daApi('meta_diaria'), TipoNotificacao.metaDiaria);
      expect(
        TipoNotificacao.daApi('meta_semanal'),
        TipoNotificacao.metaSemanal,
      );
    });

    test('avisos de meta são reconhecidos (levam ao card de metas)', () {
      Notificacao doTipo(String tipo) => Notificacao.fromJson({
        'id': 1,
        'tipo': tipo,
        'titulo': 'Sua meta de hoje tá te olhando 🎯',
        'corpo': 'Faltam só 40 min pra bater a meta.',
        'status': 'enviada',
      });

      expect(doTipo('meta_diaria').ehDeMeta, isTrue);
      expect(doTipo('meta_semanal').ehDeMeta, isTrue);
      expect(doTipo('sequencia_em_risco').ehDeMeta, isFalse);
    });

    test('tipo novo ou nulo não quebra a lista', () {
      expect(TipoNotificacao.daApi('promocao'), TipoNotificacao.desconhecido);
      expect(TipoNotificacao.daApi(null), TipoNotificacao.desconhecido);
    });
  });
}
