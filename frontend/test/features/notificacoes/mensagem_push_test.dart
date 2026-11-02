import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/router/rotas.dart';
import 'package:study_mind/features/notificacoes/data/models/mensagem_push.dart';
import 'package:study_mind/features/notificacoes/data/models/notificacao.dart';

void main() {
  group('destinoDaNotificacao', () {
    test('com sessão, abre a sessão', () {
      for (final tipo in [
        TipoNotificacao.lembrete,
        TipoNotificacao.atrasada,
        TipoNotificacao.perdida,
      ]) {
        expect(destinoDaNotificacao(tipo, 12), Rotas.sessao(12));
      }
    });

    test('metas e sequência abrem o Início', () {
      for (final tipo in [
        TipoNotificacao.metaDiaria,
        TipoNotificacao.metaSemanal,
        TipoNotificacao.sequenciaEmRisco,
      ]) {
        expect(destinoDaNotificacao(tipo, null), Rotas.inicio);
      }
    });

    test('sem destino próprio, abre a lista de notificações', () {
      for (final tipo in [
        TipoNotificacao.teste,
        TipoNotificacao.desconhecido,
        TipoNotificacao.lembrete, // a sessão foi apagada
      ]) {
        expect(destinoDaNotificacao(tipo, null), Rotas.notificacoes);
      }
    });

    test('id de sessão inválido não vira rota', () {
      expect(
        destinoDaNotificacao(TipoNotificacao.lembrete, 0),
        Rotas.notificacoes,
      );
    });
  });

  group('destinoDaUrlDaSplash', () {
    test('sem parâmetros é a abertura normal', () {
      expect(destinoDaUrlDaSplash({}), isNull);
    });

    test('tipo e sessão levam à sessão', () {
      expect(
        destinoDaUrlDaSplash({'tipo': 'lembrete', 'id_sessao': '12'}),
        Rotas.sessao(12),
      );
    });

    test('valores adulterados não levam a rota livre', () {
      expect(
        destinoDaUrlDaSplash({'tipo': '//site.exemplo', 'id_sessao': '../x'}),
        Rotas.notificacoes,
      );
    });
  });

  group('MensagemPush.deDados', () {
    test('lê o formato enviado pelo back-end (só textos)', () {
      final mensagem = MensagemPush.deDados({
        'titulo': 'Título',
        'corpo': 'Corpo',
        'id_notificacao': '5',
        'tipo': 'atrasada',
        'id_sessao': '12',
      });

      expect(mensagem.tipo, TipoNotificacao.atrasada);
      expect(mensagem.idSessao, 12);
      expect(mensagem.titulo, 'Título');
      expect(mensagem.corpo, 'Corpo');
      expect(mensagem.destino, Rotas.sessao(12));
    });

    test('sem sessão e com tipo novo não quebra', () {
      final mensagem = MensagemPush.deDados({'tipo': 'tipo_novo'});

      expect(mensagem.tipo, TipoNotificacao.desconhecido);
      expect(mensagem.idSessao, isNull);
      expect(mensagem.destino, Rotas.notificacoes);
    });
  });
}
