import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_exception.dart';
import 'package:study_mind/core/api/auth_interceptor.dart';

import '../../helpers/fakes.dart';

const _rotaProtegida = '/materias';

/// Monta o ApiClient real (dio + AuthInterceptor) apontando para um servidor falso.
class _Cenario {
  _Cenario({
    required this.storage,
    required Future<RespostaFalsa> Function(RequestOptions) servidor,
  }) : adaptador = AdaptadorFalso(servidor) {
    final opcoes = ApiClient.opcoesBase('http://servidor.teste');
    final dioSemAuth = Dio(opcoes)..httpClientAdapter = adaptador;
    final dio = Dio(opcoes)
      ..httpClientAdapter = adaptador
      ..interceptors.add(
        AuthInterceptor(
          storage: storage,
          dioSemAuth: dioSemAuth,
          aoEncerrarSessao: mensagensDeEncerramento.add,
        ),
      );
    api = ApiClient(dio);
  }

  final TokenStorageFalso storage;
  final AdaptadorFalso adaptador;
  late final ApiClient api;

  /// Uma entrada por sessão encerrada, com a mensagem do servidor.
  final List<String?> mensagensDeEncerramento = [];
  int get sessoesEncerradas => mensagensDeEncerramento.length;

  int get refreshes => adaptador.chamadasPara(AuthInterceptor.rotaRefresh);
}

/// Servidor que aceita só [tokenAceito] nas rotas protegidas e, no refresh,
/// devolve [tokenNovo] quando recebe o token de atualização 'refresh-ok'.
Future<RespostaFalsa> Function(RequestOptions) _servidor({
  String tokenAceito = 'novo',
  String tokenNovo = 'novo',
  int statusRefresh = 200,
  Duration atrasoRefresh = Duration.zero,
}) {
  return (opcoes) async {
    final cabecalho = opcoes.headers['Authorization'];
    if (opcoes.path == AuthInterceptor.rotaRefresh) {
      await Future<void>.delayed(atrasoRefresh);
      if (cabecalho != 'Bearer refresh-ok') {
        return const RespostaFalsa(401, {'erro': 'Token inválido.'});
      }
      if (statusRefresh != 200) {
        return RespostaFalsa(statusRefresh, {'erro': 'Erro interno.'});
      }
      return RespostaFalsa(200, {'token_acesso': tokenNovo});
    }
    if (opcoes.path == AuthInterceptor.rotaLogin) {
      return const RespostaFalsa(401, {'erro': 'Email ou senha inválidos.'});
    }
    if (cabecalho == 'Bearer $tokenAceito') {
      return const RespostaFalsa(200, {'ok': true});
    }
    return const RespostaFalsa(401, {'erro': 'Sessão expirada.'});
  };
}

void main() {
  test('injeta o token de acesso nas rotas protegidas', () async {
    final cenario = _Cenario(
      storage: TokenStorageFalso(tokenAcesso: 'novo'),
      servidor: _servidor(),
    );

    final resposta = await cenario.api.get(_rotaProtegida);

    expect(resposta, {'ok': true});
    expect(
      cenario.adaptador.requisicoes.single.headers['Authorization'],
      'Bearer novo',
    );
  });

  test('401 no login não tenta refresh nem apaga tokens', () async {
    final cenario = _Cenario(
      storage: TokenStorageFalso(
        tokenAcesso: 'qualquer',
        tokenAtualizacao: 'refresh-ok',
      ),
      servidor: _servidor(),
    );

    await expectLater(
      cenario.api.post(AuthInterceptor.rotaLogin, dados: {'email': 'a@b.c'}),
      throwsA(
        isA<ApiException>()
            .having((e) => e.mensagem, 'mensagem', 'Email ou senha inválidos.')
            .having((e) => e.statusCode, 'statusCode', 401),
      ),
    );

    final requisicao = cenario.adaptador.requisicoes.single;
    expect(requisicao.headers.containsKey('Authorization'), isFalse);
    expect(cenario.refreshes, 0);
    expect(cenario.storage.tokenAtualizacao, 'refresh-ok');
    expect(cenario.sessoesEncerradas, 0);
  });

  test(
    'token expirado: faz refresh, salva o novo token e repete uma vez',
    () async {
      final cenario = _Cenario(
        storage: TokenStorageFalso(
          tokenAcesso: 'velho',
          tokenAtualizacao: 'refresh-ok',
        ),
        servidor: _servidor(),
      );

      final resposta = await cenario.api.get(_rotaProtegida);

      expect(resposta, {'ok': true});
      expect(cenario.refreshes, 1);
      expect(cenario.storage.tokenAcesso, 'novo');
      final repetida = cenario.adaptador.requisicoes.last;
      expect(repetida.path, _rotaProtegida);
      expect(repetida.extra[AuthInterceptor.chaveRepetida], isTrue);
      expect(cenario.sessoesEncerradas, 0);
    },
  );

  test('refresh recusado: apaga os tokens e encerra a sessão', () async {
    final cenario = _Cenario(
      storage: TokenStorageFalso(
        tokenAcesso: 'velho',
        tokenAtualizacao: 'refresh-vencido',
      ),
      servidor: _servidor(),
    );

    await expectLater(
      cenario.api.get(_rotaProtegida),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );

    expect(cenario.storage.tokenAcesso, isNull);
    expect(cenario.storage.tokenAtualizacao, isNull);
    expect(cenario.sessoesEncerradas, 1);
  });

  test('requisição repetida com 401 de novo não faz outro refresh', () async {
    final cenario = _Cenario(
      storage: TokenStorageFalso(
        tokenAcesso: 'velho',
        tokenAtualizacao: 'refresh-ok',
      ),
      // O servidor renova o token, mas continua recusando a rota.
      servidor: _servidor(tokenAceito: 'nenhum'),
    );

    await expectLater(
      cenario.api.get(_rotaProtegida),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );

    expect(cenario.refreshes, 1);
    expect(cenario.adaptador.chamadasPara(_rotaProtegida), 2);
    expect(cenario.storage.tokenAtualizacao, isNull);
    expect(cenario.sessoesEncerradas, 1);
  });

  test('vários 401 ao mesmo tempo disparam um único refresh', () async {
    final cenario = _Cenario(
      storage: TokenStorageFalso(
        tokenAcesso: 'velho',
        tokenAtualizacao: 'refresh-ok',
      ),
      servidor: _servidor(atrasoRefresh: const Duration(milliseconds: 50)),
    );

    final respostas = await Future.wait([
      cenario.api.get(_rotaProtegida),
      cenario.api.get(_rotaProtegida),
      cenario.api.get(_rotaProtegida),
    ]);

    expect(respostas, everyElement({'ok': true}));
    expect(cenario.refreshes, 1);
  });

  test(
    'se outro refresh já trocou o token, só repete com o token atual',
    () async {
      final storage = TokenStorageFalso(
        tokenAcesso: 'velho',
        tokenAtualizacao: 'refresh-ok',
      );
      final servidorPadrao = _servidor();
      final cenario = _Cenario(
        storage: storage,
        servidor: (opcoes) {
          // Simula outra parte do app renovando o token enquanto esta
          // requisição estava a caminho.
          if (opcoes.headers['Authorization'] == 'Bearer velho') {
            storage.tokenAcesso = 'novo';
          }
          return servidorPadrao(opcoes);
        },
      );

      final resposta = await cenario.api.get(_rotaProtegida);

      expect(resposta, {'ok': true});
      expect(cenario.refreshes, 0);
    },
  );

  test('falha do servidor no refresh (500) não derruba a sessão', () async {
    final cenario = _Cenario(
      storage: TokenStorageFalso(
        tokenAcesso: 'velho',
        tokenAtualizacao: 'refresh-ok',
      ),
      servidor: _servidor(statusRefresh: 500),
    );

    await expectLater(
      cenario.api.get(_rotaProtegida),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 500)),
    );

    expect(cenario.storage.tokenAtualizacao, 'refresh-ok');
    expect(cenario.sessoesEncerradas, 0);
  });

  test(
    'senha alterada: encerra a sessão repassando a mensagem do servidor',
    () async {
      const senhaAlterada = {
        'erro': 'Sua senha foi alterada. Faça login novamente.',
      };
      final cenario = _Cenario(
        storage: TokenStorageFalso(
          tokenAcesso: 'antigo',
          tokenAtualizacao: 'refresh-antigo',
        ),
        // Back-end depois da troca de senha: recusa os dois tokens antigos.
        servidor: (_) async => const RespostaFalsa(401, senhaAlterada),
      );

      await expectLater(
        cenario.api.get(_rotaProtegida),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
      );

      expect(cenario.refreshes, 1);
      expect(cenario.storage.tokenAtualizacao, isNull);
      expect(cenario.mensagensDeEncerramento, [senhaAlterada['erro']]);
    },
  );

  test(
    'rotas de recuperação de senha não levam token nem tentam refresh',
    () async {
      final cenario = _Cenario(
        storage: TokenStorageFalso(
          tokenAcesso: 'qualquer',
          tokenAtualizacao: 'refresh-ok',
        ),
        servidor: (_) async =>
            const RespostaFalsa(401, {'erro': 'Não deveria acontecer.'}),
      );

      for (final rota in [
        AuthInterceptor.rotaEsqueciSenha,
        AuthInterceptor.rotaRedefinirSenha,
      ]) {
        await expectLater(
          cenario.api.post(rota, dados: {'email': 'a@b.c'}),
          throwsA(isA<ApiException>()),
        );
      }

      for (final requisicao in cenario.adaptador.requisicoes) {
        expect(requisicao.headers.containsKey('Authorization'), isFalse);
      }
      expect(cenario.refreshes, 0);
      expect(cenario.sessoesEncerradas, 0);
    },
  );

  test('rotas de IA usam timeout maior', () async {
    final cenario = _Cenario(
      storage: TokenStorageFalso(tokenAcesso: 'novo'),
      servidor: _servidor(),
    );

    await cenario.api.post('/chat/conversas/1/mensagens', rotaDeIa: true);
    await cenario.api.get(_rotaProtegida);

    final [ia, comum] = cenario.adaptador.requisicoes;
    expect(ia.receiveTimeout, ApiClient.timeoutIa);
    expect(comum.receiveTimeout, ApiClient.timeoutPadrao);
  });

  test('upload (FormData) é repetido com uma cópia após o refresh', () async {
    final cenario = _Cenario(
      storage: TokenStorageFalso(
        tokenAcesso: 'velho',
        tokenAtualizacao: 'refresh-ok',
      ),
      servidor: _servidor(),
    );

    // Sem a cópia, o dio recusaria reenviar o FormData já enviado.
    final resposta = await cenario.api.enviarArquivo(
      _rotaProtegida,
      campo: 'arquivo',
      bytes: [37, 80, 68, 70, 45],
      nomeArquivo: 'aula.pdf',
      tipo: 'application/pdf',
      rotaDeIa: true,
    );

    expect(resposta, {'ok': true});
    expect(cenario.refreshes, 1);
    final [original, _, repetida] = cenario.adaptador.requisicoes;
    expect(repetida.extra[AuthInterceptor.chaveRepetida], isTrue);
    expect(repetida.data, isA<FormData>());
    expect(identical(repetida.data, original.data), isFalse);
    expect(repetida.receiveTimeout, ApiClient.timeoutIa);
  });
}
