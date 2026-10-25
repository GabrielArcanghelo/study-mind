import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_provider.dart';

/// Estado do envio do formulário de login: carregando / erro / concluído.
final loginControllerProvider =
    NotifierProvider.autoDispose<LoginController, AsyncValue<void>>(
      LoginController.new,
    );

class LoginController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> entrar({required String email, required String senha}) async {
    state = const AsyncLoading();
    final resultado = await AsyncValue.guard(
      () => ref.read(authProvider.notifier).entrar(email: email, senha: senha),
    );
    // A tela pode ter sido fechada pelo redirect enquanto esperávamos.
    if (ref.mounted) state = resultado;
  }
}

/// Estado do envio do formulário de cadastro.
final cadastroControllerProvider =
    NotifierProvider.autoDispose<CadastroController, AsyncValue<void>>(
      CadastroController.new,
    );

class CadastroController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    state = const AsyncLoading();
    final resultado = await AsyncValue.guard(
      () => ref
          .read(authProvider.notifier)
          .cadastrar(nome: nome, email: email, senha: senha),
    );
    if (ref.mounted) state = resultado;
  }
}

/// Envio do pedido de código (tela "Esqueci minha senha").
final solicitarCodigoControllerProvider =
    NotifierProvider.autoDispose<SolicitarCodigoController, AsyncValue<void>>(
      SolicitarCodigoController.new,
    );

/// Botão "Reenviar código" da tela do código. Mesma lógica, estado separado:
/// assim o carregamento do reenvio não aparece na tela anterior.
final reenvioCodigoControllerProvider =
    NotifierProvider.autoDispose<SolicitarCodigoController, AsyncValue<void>>(
      SolicitarCodigoController.new,
    );

class SolicitarCodigoController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Devolve `true` se o back-end aceitou o pedido, para a tela navegar.
  Future<bool> solicitar(String email) async {
    state = const AsyncLoading();
    final resultado = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).solicitarCodigo(email),
    );
    if (ref.mounted) state = resultado;
    return !resultado.hasError;
  }
}

/// Envio do código + nova senha.
final redefinirSenhaControllerProvider =
    NotifierProvider.autoDispose<RedefinirSenhaController, AsyncValue<void>>(
      RedefinirSenhaController.new,
    );

class RedefinirSenhaController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Devolve `true` se a senha foi trocada, para a tela voltar ao login.
  Future<bool> redefinir({
    required String email,
    required String codigo,
    required String novaSenha,
  }) async {
    state = const AsyncLoading();
    final resultado = await AsyncValue.guard(
      () => ref
          .read(authRepositoryProvider)
          .redefinirSenha(email: email, codigo: codigo, novaSenha: novaSenha),
    );
    if (ref.mounted) state = resultado;
    return !resultado.hasError;
  }
}
