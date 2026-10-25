import '../../../core/api/api_client.dart';
import '../../../core/armazenamento/token_storage.dart';
import 'models/sessao_login.dart';
import 'models/usuario.dart';

/// Único ponto da feature de autenticação que conversa com a API.
class AuthRepository {
  AuthRepository(this._api, this._storage);

  final ApiClient _api;
  final TokenStorage _storage;

  /// `POST /auth/login`. Salva os dois tokens e os dados do usuário.
  Future<Usuario> entrar({required String email, required String senha}) async {
    final json = await _api.post(
      '/auth/login',
      dados: {'email': email, 'senha': senha},
    ) as Map<String, dynamic>;

    final sessao = SessaoLogin.fromJson(json);
    await _storage.salvarSessao(
      tokenAcesso: sessao.tokenAcesso,
      tokenAtualizacao: sessao.tokenAtualizacao,
      usuario: sessao.usuario.toJson(),
    );
    return sessao.usuario;
  }

  /// `POST /auth/registrar`. Não devolve tokens: depois é preciso entrar.
  Future<Usuario> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    final json = await _api.post(
      '/auth/registrar',
      dados: {'nome': nome, 'email': email, 'senha': senha},
    ) as Map<String, dynamic>;
    return Usuario.fromJson(json['usuario'] as Map<String, dynamic>);
  }

  /// `POST /auth/esqueci-senha`. A resposta é sempre a mesma, exista ou não a
  /// conta (o back-end não revela quem está cadastrado). Devolve a mensagem.
  Future<String> solicitarCodigo(String email) async {
    final json = await _api.post(
      '/auth/esqueci-senha',
      dados: {'email': email},
    ) as Map<String, dynamic>;
    return json['mensagem'] as String;
  }

  /// `POST /auth/redefinir-senha`. Não faz login: o aluno volta à tela de
  /// login e entra com a senha nova.
  Future<void> redefinirSenha({
    required String email,
    required String codigo,
    required String novaSenha,
  }) async {
    await _api.post(
      '/auth/redefinir-senha',
      dados: {'email': email, 'codigo': codigo, 'nova_senha': novaSenha},
    );
  }

  /// Usuário da última sessão, se ainda houver token de atualização salvo.
  ///
  /// Não há rota `/auth/me`: a validade do token só é conferida na primeira
  /// chamada à API, e o interceptor renova o token de acesso se precisar.
  Future<Usuario?> usuarioDaSessaoSalva() async {
    try {
      final tokenAtualizacao = await _storage.lerTokenAtualizacao();
      final usuario = await _storage.lerUsuario();
      if (tokenAtualizacao == null || usuario == null) return null;
      return Usuario.fromJson(usuario);
    } catch (_) {
      // Dados corrompidos ou ilegíveis: começa do zero em vez de travar o app.
      await _storage.limpar();
      return null;
    }
  }

  /// Logout local (o back-end não tem rota de logout).
  Future<void> sair() => _storage.limpar();
}
