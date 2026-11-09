import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_providers.dart';
import 'package:study_mind/features/auth/providers/auth_provider.dart';
import 'package:study_mind/features/perfil/providers/perfil_provider.dart';

import '../../helpers/fakes.dart';

/// App já logado como "Ana", falando com um servidor falso.
Future<({ProviderContainer container, TokenStorageFalso storage})> _logado(
  Future<RespostaFalsa> Function(RequestOptions) servidor,
) async {
  final storage = TokenStorageFalso(
    tokenAcesso: 'acesso',
    tokenAtualizacao: 'refresh',
    usuario: {'id': 1, 'nome': 'Ana', 'email': 'ana@teste.com'},
  );
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = AdaptadorFalso(servidor);
  final container = ProviderContainer(
    overrides: [
      tokenStorageProvider.overrideWithValue(storage),
      apiClientProvider.overrideWithValue(ApiClient(dio)),
    ],
  );
  container.read(authProvider);
  await Future<void>.delayed(Duration.zero); // restaura a sessão salva
  return (container: container, storage: storage);
}

String? _nomeLogado(ProviderContainer container) {
  final estado = container.read(authProvider);
  return estado is AuthAutenticado ? estado.usuario.nome : null;
}

void main() {
  test(
    'salvar o nome atualiza o authProvider na hora (saudação do Início)',
    () async {
      final cenario = await _logado(
        (_) async => const RespostaFalsa(200, {
          'id': 1,
          'nome': 'Beatriz',
          'email': 'ana@teste.com',
        }),
      );
      addTearDown(cenario.container.dispose);
      final assinatura = cenario.container.listen(
        salvarNomeControllerProvider,
        (_, _) {},
      );
      addTearDown(assinatura.close);

      final salvou = await cenario.container
          .read(salvarNomeControllerProvider.notifier)
          .salvar('Beatriz');

      expect(salvou, isTrue);
      expect(_nomeLogado(cenario.container), 'Beatriz');
      expect(cenario.storage.usuario?['nome'], 'Beatriz');
    },
  );

  test('abrir o Perfil traz o nome alterado em outro aparelho', () async {
    final cenario = await _logado(
      (_) async => const RespostaFalsa(200, {
        'id': 1,
        'nome': 'Nome do outro navegador',
        'email': 'ana@teste.com',
      }),
    );
    addTearDown(cenario.container.dispose);
    final assinatura = cenario.container.listen(perfilProvider, (_, _) {});
    addTearDown(assinatura.close);

    await cenario.container.read(perfilProvider.future);

    expect(_nomeLogado(cenario.container), 'Nome do outro navegador');
  });

  test('pedir e confirmar troca de e-mail atualiza o authProvider', () async {
    final cenario = await _logado((opcoes) async {
      if (opcoes.path == '/perfil/email/codigo') {
        return const RespostaFalsa(200, {
          'mensagem': 'Enviamos um código de 6 dígitos.',
        });
      }
      return const RespostaFalsa(200, {
        'mensagem': 'E-mail alterado com sucesso.',
        'usuario': {'id': 1, 'nome': 'Ana', 'email': 'ana.nova@teste.com'},
      });
    });
    addTearDown(cenario.container.dispose);
    final subPedir = cenario.container.listen(
      pedirCodigoEmailControllerProvider,
      (_, _) {},
    );
    final subConfirmar = cenario.container.listen(
      confirmarEmailControllerProvider,
      (_, _) {},
    );
    addTearDown(() {
      subPedir.close();
      subConfirmar.close();
    });

    final pediu = await cenario.container
        .read(pedirCodigoEmailControllerProvider.notifier)
        .pedir(novoEmail: 'ana.nova@teste.com', senhaAtual: 'segredo123');
    expect(pediu, isTrue);

    final trocou = await cenario.container
        .read(confirmarEmailControllerProvider.notifier)
        .confirmar('123456');
    expect(trocou, isTrue);

    final estado = cenario.container.read(authProvider) as AuthAutenticado;
    expect(estado.usuario.email, 'ana.nova@teste.com');
    expect(cenario.storage.usuario?['email'], 'ana.nova@teste.com');
  });

  test('trocar a senha mantém o aparelho logado com os tokens novos', () async {
    final cenario = await _logado(
      (_) async => const RespostaFalsa(200, {
        'mensagem': 'Senha alterada com sucesso.',
        'token_acesso': 'acesso-novo',
        'token_atualizacao': 'refresh-novo',
        'usuario': {'id': 1, 'nome': 'Ana', 'email': 'ana@teste.com'},
      }),
    );
    addTearDown(cenario.container.dispose);
    final assinatura = cenario.container.listen(
      alterarSenhaControllerProvider,
      (_, _) {},
    );
    addTearDown(assinatura.close);

    final alterou = await cenario.container
        .read(alterarSenhaControllerProvider.notifier)
        .alterar(senhaAtual: 'segredo123', novaSenha: 'outra-456');

    expect(alterou, isTrue);
    expect(cenario.container.read(authProvider), isA<AuthAutenticado>());
    expect(cenario.storage.tokenAtualizacao, 'refresh-novo');
  });

  test('senha atual errada: erro na tela e o aluno continua logado', () async {
    final cenario = await _logado(
      (_) async => const RespostaFalsa(403, {'erro': 'Senha atual incorreta.'}),
    );
    addTearDown(cenario.container.dispose);
    final assinatura = cenario.container.listen(
      alterarSenhaControllerProvider,
      (_, _) {},
    );
    addTearDown(assinatura.close);

    final alterou = await cenario.container
        .read(alterarSenhaControllerProvider.notifier)
        .alterar(senhaAtual: 'errada', novaSenha: 'outra-456');

    expect(alterou, isFalse);
    expect(
      cenario.container.read(alterarSenhaControllerProvider).error.toString(),
      'Senha atual incorreta.',
    );
    expect(cenario.container.read(authProvider), isA<AuthAutenticado>());
  });

  test('excluir a conta leva ao login com a confirmação', () async {
    final cenario = await _logado(
      (_) async =>
          const RespostaFalsa(200, {'mensagem': 'Conta excluída com sucesso.'}),
    );
    addTearDown(cenario.container.dispose);
    final assinatura = cenario.container.listen(
      excluirContaControllerProvider,
      (_, _) {},
    );
    addTearDown(assinatura.close);

    await cenario.container
        .read(excluirContaControllerProvider.notifier)
        .excluir('segredo123');

    final estado = cenario.container.read(authProvider);
    expect(estado, isA<AuthNaoAutenticado>());
    expect(
      (estado as AuthNaoAutenticado).aviso,
      AuthNotifier.mensagemContaExcluida,
    );
    expect(cenario.storage.tokenAtualizacao, isNull);
  });
}
