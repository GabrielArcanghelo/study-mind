import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_exception.dart';
import 'package:study_mind/features/perfil/data/perfil_repository.dart';

import '../../helpers/fakes.dart';

const _usuarioSalvo = {'id': 1, 'nome': 'Ana', 'email': 'ana@teste.com'};

/// Repository real sobre um ApiClient que fala com um servidor falso.
({
  PerfilRepository repositorio,
  AdaptadorFalso adaptador,
  TokenStorageFalso storage,
})
_montar(Future<RespostaFalsa> Function(RequestOptions) servidor) {
  final adaptador = AdaptadorFalso(servidor);
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  final storage = TokenStorageFalso(
    tokenAcesso: 'acesso-antigo',
    tokenAtualizacao: 'refresh-antigo',
    usuario: _usuarioSalvo,
  );
  return (
    repositorio: PerfilRepository(ApiClient(dio), storage),
    adaptador: adaptador,
    storage: storage,
  );
}

void main() {
  test('carregar faz GET /perfil e atualiza o usuário salvo', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(200, {
        'id': 1,
        'nome': 'Ana Souza',
        'email': 'ana@teste.com',
      }),
    );

    final usuario = await cenario.repositorio.carregar();

    expect(cenario.adaptador.requisicoes.single.path, '/perfil');
    expect(usuario.nome, 'Ana Souza');
    expect(cenario.storage.usuario?['nome'], 'Ana Souza');
  });

  test('alterarNome faz PUT /perfil e salva o nome novo no aparelho', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(200, {
        'id': 1,
        'nome': 'Ana Souza',
        'email': 'ana@teste.com',
      }),
    );

    final usuario = await cenario.repositorio.alterarNome('Ana Souza');

    final requisicao = cenario.adaptador.requisicoes.single;
    expect(requisicao.method, 'PUT');
    expect(requisicao.path, '/perfil');
    expect(requisicao.data, {'nome': 'Ana Souza'});
    expect(usuario.nome, 'Ana Souza');
    expect(cenario.storage.usuario?['nome'], 'Ana Souza');
    // Os tokens não mudam.
    expect(cenario.storage.tokenAcesso, 'acesso-antigo');
  });

  test('alterarSenha envia as senhas e salva os DOIS tokens novos', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(200, {
        'mensagem': 'Senha alterada com sucesso.',
        'token_acesso': 'acesso-novo',
        'token_atualizacao': 'refresh-novo',
        'usuario': _usuarioSalvo,
      }),
    );

    await cenario.repositorio.alterarSenha(
      senhaAtual: 'segredo123',
      novaSenha: 'outra-456',
    );

    final requisicao = cenario.adaptador.requisicoes.single;
    expect(requisicao.method, 'PUT');
    expect(requisicao.path, '/perfil/senha');
    expect(requisicao.data, {
      'senha_atual': 'segredo123',
      'nova_senha': 'outra-456',
    });
    expect(cenario.storage.tokenAcesso, 'acesso-novo');
    expect(cenario.storage.tokenAtualizacao, 'refresh-novo');
  });

  test('senha atual errada: ApiException 403 e os tokens continuam', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(403, {'erro': 'Senha atual incorreta.'}),
    );

    await expectLater(
      cenario.repositorio.alterarSenha(senhaAtual: 'x', novaSenha: 'y12345'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 403)
            .having((e) => e.mensagem, 'mensagem', 'Senha atual incorreta.'),
      ),
    );
    expect(cenario.storage.tokenAcesso, 'acesso-antigo');
    expect(cenario.storage.tokenAtualizacao, 'refresh-antigo');
  });

  test(
    'excluirConta faz DELETE /perfil com a senha e limpa o aparelho',
    () async {
      final cenario = _montar(
        (_) async => const RespostaFalsa(200, {
          'mensagem': 'Conta excluída com sucesso.',
        }),
      );

      await cenario.repositorio.excluirConta('segredo123');

      final requisicao = cenario.adaptador.requisicoes.single;
      expect(requisicao.method, 'DELETE');
      expect(requisicao.path, '/perfil');
      expect(requisicao.data, {'senha': 'segredo123'});
      expect(cenario.storage.tokenAcesso, isNull);
      expect(cenario.storage.tokenAtualizacao, isNull);
      expect(cenario.storage.usuario, isNull);
    },
  );

  test('exclusão recusada não apaga nada do aparelho', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(403, {'erro': 'Senha incorreta.'}),
    );

    await expectLater(
      cenario.repositorio.excluirConta('errada'),
      throwsA(isA<ApiException>()),
    );
    expect(cenario.storage.tokenAtualizacao, 'refresh-antigo');
    expect(cenario.storage.usuario, _usuarioSalvo);
  });
}
