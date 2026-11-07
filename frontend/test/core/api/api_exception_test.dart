import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_exception.dart';

DioException _erroComResposta(int status, Object? corpo) {
  final opcoes = RequestOptions(path: '/teste');
  return DioException.badResponse(
    statusCode: status,
    requestOptions: opcoes,
    response: Response(requestOptions: opcoes, statusCode: status, data: corpo),
  );
}

void main() {
  group('ApiException.deDioException', () {
    test('usa o campo "erro" do JSON e guarda o status', () {
      final excecao = ApiException.deDioException(
        _erroComResposta(401, {'erro': 'Email ou senha inválidos.'}),
      );

      expect(excecao.mensagem, 'Email ou senha inválidos.');
      expect(excecao.statusCode, 401);
      expect(excecao.naoAutorizado, isTrue);
    });

    test('sem resposta do servidor vira erro de conexão', () {
      final excecao = ApiException.deDioException(
        DioException.connectionError(
          requestOptions: RequestOptions(path: '/teste'),
          reason: 'recusada',
        ),
      );

      expect(excecao.mensagem, ApiException.mensagemSemConexao);
      expect(excecao.statusCode, isNull);
      expect(excecao.semConexao, isTrue);
    });

    test('tempo esgotado tem mensagem própria, sem status', () {
      final excecao = ApiException.deDioException(
        DioException.receiveTimeout(
          timeout: const Duration(seconds: 120),
          requestOptions: RequestOptions(path: '/teste'),
        ),
      );

      expect(excecao.mensagem, ApiException.mensagemTempoEsgotado);
      expect(excecao.statusCode, isNull);
    });

    test('resposta fora do padrão {"erro"} recebe mensagem genérica', () {
      final excecao = ApiException.deDioException(
        _erroComResposta(500, '<html>Internal Server Error</html>'),
      );

      expect(excecao.mensagem, contains('500'));
      expect(excecao.statusCode, 500);
    });
  });

  group('classificação pelo status', () {
    test('429 é limite diário do chat', () {
      const excecao = ApiException('Limite atingido', statusCode: 429);
      expect(excecao.limiteDiarioAtingido, isTrue);
      expect(excecao.falhaDaIa, isFalse);
    });

    test('502 é falha da IA', () {
      const excecao = ApiException('Detalhe técnico', statusCode: 502);
      expect(excecao.falhaDaIa, isTrue);
      expect(excecao.limiteDiarioAtingido, isFalse);
    });
  });

  group('ApiException.mensagemDe', () {
    test('devolve a mensagem de uma ApiException', () {
      expect(ApiException.mensagemDe(const ApiException('Olá')), 'Olá');
    });

    test('não expõe detalhes de erros que não vieram da API', () {
      final mensagem = ApiException.mensagemDe(StateError('detalhe interno'));
      expect(mensagem, isNot(contains('detalhe interno')));
    });
  });

  group('ApiException.mensagemParaIa', () {
    test('502 vira mensagem amigável, sem o detalhe técnico', () {
      const excecao = ApiException(
        'Não foi possível gerar os flashcards: A API do Gemini devolveu erro 500',
        statusCode: 502,
      );
      final mensagem = ApiException.mensagemParaIa(excecao);
      expect(mensagem, ApiException.mensagemFalhaIa);
      expect(mensagem, isNot(contains('Gemini')));
    });

    test('outros erros mantêm a mensagem do back-end', () {
      const excecao = ApiException('Assunto não encontrado.', statusCode: 404);
      expect(ApiException.mensagemParaIa(excecao), 'Assunto não encontrado.');
    });
  });

  group('Erros do PDF → assuntos', () {
    test('arquivo recusado, sem assuntos e limite não são passageiros', () {
      for (final status in [400, 413, 422, 429]) {
        final excecao = ApiException.deDioException(
          _erroComResposta(status, {'erro': 'Mensagem $status'}),
        );
        expect(excecao.statusCode, status);
        expect(excecao.mensagem, 'Mensagem $status');
        expect(excecao.falhaPassageira, isFalse, reason: 'status $status');
      }
    });

    test('429 é o limite diário da IA', () {
      final excecao = ApiException.deDioException(
        _erroComResposta(429, {
          'erro': 'Você atingiu o limite de 30 usos da IA por dia.',
        }),
      );
      expect(excecao.limiteDiarioAtingido, isTrue);
    });

    test('IA fora do ar e falta de conexão oferecem tentar de novo', () {
      expect(const ApiException('x', statusCode: 502).falhaPassageira, isTrue);
      expect(const ApiException('x').falhaPassageira, isTrue);
    });

    test('503 é IA ocupada: passageira, com a mensagem do back-end', () {
      final excecao = ApiException.deDioException(
        _erroComResposta(503, {
          'erro': 'Muitos alunos estão usando a IA agora. Tente novamente em instantes.',
        }),
      );
      expect(excecao.iaOcupada, isTrue);
      expect(excecao.falhaPassageira, isTrue);
      expect(excecao.limiteDiarioAtingido, isFalse);
      expect(
        ApiException.mensagemParaIa(excecao),
        'Muitos alunos estão usando a IA agora. Tente novamente em instantes.',
      );
    });
  });
}
