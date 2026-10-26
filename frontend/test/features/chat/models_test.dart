import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/features/chat/data/models/conversa.dart';
import 'package:study_mind/features/chat/data/models/mensagem_chat.dart';
import 'package:study_mind/features/chat/data/models/resposta_mensagem.dart';

void main() {
  group('Conversa', () {
    test('lê os campos e a data em UTC', () {
      final conversa = Conversa.fromJson({
        'id': 4,
        'titulo': 'Frações',
        'id_assunto': 9,
        'atualizado_em': '2026-10-14T15:30:00.123456Z',
      });

      expect(conversa.id, 4);
      expect(conversa.titulo, 'Frações');
      expect(conversa.idAssunto, 9);
      expect(conversa.ligadaAAssunto, isTrue);
      expect(
        conversa.atualizadoEm,
        DateTime.utc(2026, 10, 14, 15, 30, 0, 123, 456),
      );
    });

    test('título e assunto são opcionais', () {
      final conversa = Conversa.fromJson({
        'id': 1,
        'titulo': null,
        'id_assunto': null,
        'atualizado_em': '2026-10-14T15:30:00Z',
      });

      expect(conversa.titulo, isNull);
      expect(conversa.ligadaAAssunto, isFalse);
    });
  });

  group('MensagemChat', () {
    test('lê mensagem do assistente com questionário gerado', () {
      final mensagem = MensagemChat.fromJson({
        'id': 12,
        'papel': 'assistente',
        'conteudo': '**Pronto!**',
        'intencao': 'gerar_questionario',
        'id_questionario_gerado': 33,
        'criado_em': '2026-10-14T15:30:00Z',
      });

      expect(mensagem.doAssistente, isTrue);
      expect(mensagem.intencao, 'gerar_questionario');
      expect(mensagem.idQuestionarioGerado, 33);
      expect(mensagem.criadoEm, DateTime.utc(2026, 10, 14, 15, 30));
    });

    test('lê mensagem do aluno sem referências', () {
      final mensagem = MensagemChat.fromJson({
        'id': 11,
        'papel': 'usuario',
        'conteudo': 'Oi',
        'intencao': null,
        'id_questionario_gerado': null,
        'criado_em': '2026-10-14T15:29:59Z',
      });

      expect(mensagem.doAssistente, isFalse);
      expect(mensagem.idQuestionarioGerado, isNull);
    });

    test('papel desconhecido é rejeitado', () {
      expect(
        () => MensagemChat.fromJson({
          'id': 1,
          'papel': 'sistema',
          'conteudo': 'x',
          'criado_em': '2026-10-14T15:29:59Z',
        }),
        throwsFormatException,
      );
    });
  });

  group('RespostaMensagem', () {
    const base = {
      'mensagem': {
        'id': 12,
        'papel': 'assistente',
        'conteudo': 'Olá',
        'intencao': 'conversa',
        'id_questionario_gerado': null,
        'criado_em': '2026-10-14T15:30:00Z',
      },
      'id_questionario': null,
      'flashcards_criados': 0,
      'uso': {'mensagens_hoje': 3, 'limite_diario': 30},
    };

    test('lê mensagem, contagem de flashcards e uso', () {
      final resposta = RespostaMensagem.fromJson({
        ...base,
        'flashcards_criados': 5,
        'id_questionario': 8,
      });

      expect(resposta.mensagem.conteudo, 'Olá');
      expect(resposta.flashcardsCriados, 5);
      expect(resposta.idQuestionario, 8);
      expect(resposta.mensagensHoje, 3);
      expect(resposta.limiteDiario, 30);
      expect(resposta.atingiuLimite, isFalse);
    });

    test('atingiuLimite quando usou todas as mensagens do dia', () {
      final resposta = RespostaMensagem.fromJson({
        ...base,
        'uso': {'mensagens_hoje': 30, 'limite_diario': 30},
      });

      expect(resposta.atingiuLimite, isTrue);
    });
  });
}
