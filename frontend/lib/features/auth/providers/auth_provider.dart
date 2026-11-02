import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../notificacoes/providers/notificacoes_provider.dart';
import '../data/auth_repository.dart';
import '../data/models/usuario.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(tokenStorageProvider),
  ),
);

/// Estado de autenticação do app. O go_router redireciona com base nele.
sealed class EstadoAuth {
  const EstadoAuth();
}

/// Lendo o armazenamento na abertura do app (tela de Splash).
class AuthVerificando extends EstadoAuth {
  const AuthVerificando();
}

class AuthAutenticado extends EstadoAuth {
  const AuthAutenticado(this.usuario);
  final Usuario usuario;
}

class AuthNaoAutenticado extends EstadoAuth {
  const AuthNaoAutenticado({this.motivo, this.aviso});

  /// Explicação mostrada no login como erro, ex.: quando a sessão expira.
  final String? motivo;

  /// Confirmação mostrada no login como sucesso, ex.: conta excluída.
  final String? aviso;
}

final authProvider = NotifierProvider<AuthNotifier, EstadoAuth>(
  AuthNotifier.new,
);

class AuthNotifier extends Notifier<EstadoAuth> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);

  /// Mesmo texto do 401 do back-end (`revoked_token_loader` em
  /// `backend/app/erros.py`) quando a senha foi trocada em outro aparelho.
  /// O 401 não tem outro campo que diferencie os casos, por isso o texto.
  static const mensagemSenhaAlterada =
      'Sua senha foi alterada. Faça login novamente.';
  static const mensagemSessaoExpirada = 'Sua sessão expirou. Entre novamente.';

  /// Mesmo texto do 401 do back-end (`user_lookup_error_loader` em
  /// `backend/app/erros.py`) quando a conta foi excluída em outro aparelho.
  static const mensagemUsuarioInexistente =
      'Usuário não encontrado. Faça login novamente.';
  static const mensagemContaExcluidaEmOutroAparelho =
      'Esta conta não existe mais. Ela pode ter sido excluída em outro aparelho.';
  static const mensagemContaExcluida =
      'Sua conta e todos os seus dados foram excluídos.';

  @override
  EstadoAuth build() {
    final assinatura = ref
        .read(eventosSessaoProvider)
        .expiracoes
        .listen(_sessaoExpirada);
    ref.onDispose(assinatura.cancel);

    _restaurarSessao();
    return const AuthVerificando();
  }

  Future<void> _restaurarSessao() async {
    final usuario = await _repository.usuarioDaSessaoSalva();
    state = usuario == null
        ? const AuthNaoAutenticado()
        : AuthAutenticado(usuario);
  }

  /// Lança [ApiException] se o back-end recusar (ex.: senha errada).
  Future<void> entrar({required String email, required String senha}) async {
    final usuario = await _repository.entrar(email: email, senha: senha);
    state = AuthAutenticado(usuario);
  }

  /// Cadastra e já entra, pois `/auth/registrar` não devolve tokens.
  Future<void> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    await _repository.cadastrar(nome: nome, email: email, senha: senha);
    try {
      await entrar(email: email, senha: senha);
    } on ApiException catch (erro) {
      throw ApiException(
        'Conta criada, mas não foi possível entrar agora. Faça login.',
        statusCode: erro.statusCode,
      );
    }
  }

  /// O aparelho sai do servidor **antes** de limpar a sessão, porque o
  /// `DELETE /dispositivos` precisa do token de acesso. Falha ou demora nessa
  /// etapa não impede a saída.
  Future<void> sair() async {
    await ref.read(registroDispositivoProvider).removerDoAparelho();
    await _repository.sair();
    state = const AuthNaoAutenticado();
  }

  /// Dados do usuário mudaram no Perfil (nome editado, senha trocada).
  /// Quem lê o [authProvider] (ex.: a saudação do Início) atualiza na hora.
  /// O armazenamento já foi atualizado pelo repository.
  void usuarioAtualizado(Usuario usuario) {
    if (state is! AuthAutenticado) return;
    state = AuthAutenticado(usuario);
  }

  /// Conta excluída neste aparelho. O repository já apagou os tokens.
  void contaExcluida() {
    state = const AuthNaoAutenticado(aviso: mensagemContaExcluida);
  }

  /// A troca de senha e a conta excluída em outro aparelho ganham mensagem
  /// própria; os demais 401 (token vencido, inválido...) continuam como
  /// "sessão expirou".
  void _sessaoExpirada(String? mensagemDoServidor) {
    if (state is AuthNaoAutenticado) return;
    state = AuthNaoAutenticado(
      motivo: switch (mensagemDoServidor) {
        mensagemSenhaAlterada => mensagemSenhaAlterada,
        mensagemUsuarioInexistente => mensagemContaExcluidaEmOutroAparelho,
        _ => mensagemSessaoExpirada,
      },
    );
  }
}
