import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../shared/providers/acao_controller.dart';
import '../../auth/data/models/usuario.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/perfil_repository.dart';

final perfilRepositoryProvider = Provider<PerfilRepository>(
  (ref) => PerfilRepository(
    ref.watch(apiClientProvider),
    ref.watch(tokenStorageProvider),
  ),
);

/// Dados da conta ao abrir o Perfil (`GET /perfil`).
///
/// A fonte única do usuário logado continua sendo o [authProvider]: este
/// provider só controla o carregamento da tela (loading / erro) e, se o nome
/// mudou em outro aparelho, repassa o valor novo para o [authProvider].
final perfilProvider = FutureProvider.autoDispose<Usuario>((ref) async {
  final auth = ref.read(authProvider.notifier);
  final usuario = await ref.watch(perfilRepositoryProvider).carregar();
  auth.usuarioAtualizado(usuario);
  return usuario;
});

/// Salvar o nome editado.
final salvarNomeControllerProvider =
    NotifierProvider.autoDispose<SalvarNomeController, AsyncValue<void>>(
      SalvarNomeController.new,
    );

class SalvarNomeController extends AcaoController {
  Future<bool> salvar(String nome) {
    // Lido antes do await: se a tela fechar no meio, o ref deixa de valer,
    // mas a saudação do Início ainda precisa receber o nome novo.
    final auth = ref.read(authProvider.notifier);
    final repositorio = ref.read(perfilRepositoryProvider);
    return executar(() async {
      auth.usuarioAtualizado(await repositorio.alterarNome(nome));
    });
  }
}

/// Primeiro passo da troca de e-mail: pedir o código (também usado no
/// "Reenviar código"). O estado guarda a mensagem do back-end.
final pedirCodigoEmailControllerProvider =
    NotifierProvider.autoDispose<PedirCodigoEmailController, AsyncValue<void>>(
      PedirCodigoEmailController.new,
    );

class PedirCodigoEmailController extends AcaoController {
  Future<bool> pedir({required String novoEmail, required String senhaAtual}) {
    final repositorio = ref.read(perfilRepositoryProvider);
    return executar(
      () => repositorio.pedirCodigoTrocaEmail(
        novoEmail: novoEmail,
        senhaAtual: senhaAtual,
      ),
    );
  }
}

/// Segundo passo da troca de e-mail: confirmar o código.
final confirmarEmailControllerProvider =
    NotifierProvider.autoDispose<ConfirmarEmailController, AsyncValue<void>>(
      ConfirmarEmailController.new,
    );

class ConfirmarEmailController extends AcaoController {
  Future<bool> confirmar(String codigo) {
    final auth = ref.read(authProvider.notifier);
    final repositorio = ref.read(perfilRepositoryProvider);
    return executar(() async {
      auth.usuarioAtualizado(await repositorio.confirmarTrocaEmail(codigo));
    });
  }
}

/// Trocar a senha estando logado.
final alterarSenhaControllerProvider =
    NotifierProvider.autoDispose<AlterarSenhaController, AsyncValue<void>>(
      AlterarSenhaController.new,
    );

class AlterarSenhaController extends AcaoController {
  Future<bool> alterar({
    required String senhaAtual,
    required String novaSenha,
  }) {
    final auth = ref.read(authProvider.notifier);
    final repositorio = ref.read(perfilRepositoryProvider);
    return executar(() async {
      auth.usuarioAtualizado(
        await repositorio.alterarSenha(
          senhaAtual: senhaAtual,
          novaSenha: novaSenha,
        ),
      );
    });
  }
}

/// Excluir a conta (direito de eliminação da LGPD).
final excluirContaControllerProvider =
    NotifierProvider.autoDispose<ExcluirContaController, AsyncValue<void>>(
      ExcluirContaController.new,
    );

class ExcluirContaController extends AcaoController {
  /// Depois de excluir, o [authProvider] vira "não autenticado" e o
  /// go_router leva ao login, que mostra a confirmação.
  Future<bool> excluir(String senha) {
    final auth = ref.read(authProvider.notifier);
    final repositorio = ref.read(perfilRepositoryProvider);
    return executar(() async {
      await repositorio.excluirConta(senha);
      auth.contaExcluida();
    });
  }
}
