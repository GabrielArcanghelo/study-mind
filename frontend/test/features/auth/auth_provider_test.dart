import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_providers.dart';
import 'package:study_mind/features/auth/providers/auth_provider.dart';

import '../../helpers/fakes.dart';

/// Container com uma sessão salva: o app abre já autenticado.
Future<ProviderContainer> _logado() async {
  final container = ProviderContainer(
    overrides: [
      tokenStorageProvider.overrideWithValue(
        TokenStorageFalso(
          tokenAcesso: 'acesso',
          tokenAtualizacao: 'refresh',
          usuario: {'id': 1, 'nome': 'Ana', 'email': 'ana@teste.com'},
        ),
      ),
    ],
  );
  container.read(authProvider);
  await Future<void>.delayed(Duration.zero); // restaura a sessão salva
  expect(container.read(authProvider), isA<AuthAutenticado>());
  return container;
}

String? _motivo(ProviderContainer container) =>
    (container.read(authProvider) as AuthNaoAutenticado).motivo;

void main() {
  test('senha alterada em outro aparelho: o login explica o motivo', () async {
    final container = await _logado();
    addTearDown(container.dispose);

    container
        .read(eventosSessaoProvider)
        .notificarExpiracao(AuthNotifier.mensagemSenhaAlterada);
    await Future<void>.delayed(Duration.zero);

    expect(_motivo(container), 'Sua senha foi alterada. Faça login novamente.');
  });

  test('outros 401 continuam como "sessão expirou"', () async {
    final container = await _logado();
    addTearDown(container.dispose);

    container
        .read(eventosSessaoProvider)
        .notificarExpiracao('Token inválido. Faça login novamente.');
    await Future<void>.delayed(Duration.zero);

    expect(_motivo(container), AuthNotifier.mensagemSessaoExpirada);
  });

  test('conta excluída em outro aparelho: o login explica o motivo', () async {
    final container = await _logado();
    addTearDown(container.dispose);

    container
        .read(eventosSessaoProvider)
        .notificarExpiracao(AuthNotifier.mensagemUsuarioInexistente);
    await Future<void>.delayed(Duration.zero);

    expect(
      _motivo(container),
      AuthNotifier.mensagemContaExcluidaEmOutroAparelho,
    );
  });
}
