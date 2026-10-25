import '../../../core/api/api_client.dart';
import '../../../core/armazenamento/token_storage.dart';
import '../../auth/data/models/sessao_login.dart';
import '../../auth/data/models/usuario.dart';

/// Único ponto da feature de perfil que conversa com a API (`/perfil`).
///
/// Também mantém os dados salvos no aparelho em dia: o nome novo, os tokens
/// novos da troca de senha e a limpeza ao excluir a conta.
class PerfilRepository {
  PerfilRepository(this._api, this._storage);

  final ApiClient _api;
  final TokenStorage _storage;

  /// `GET /perfil`. Traz o nome mesmo que tenha sido alterado em outro
  /// aparelho, e já atualiza a cópia salva.
  Future<Usuario> carregar() async {
    final json = await _api.get('/perfil') as Map<String, dynamic>;
    final usuario = Usuario.fromJson(json);
    await _storage.salvarUsuario(usuario.toJson());
    return usuario;
  }

  /// `PUT /perfil`. Só o nome pode ser alterado (o e-mail é só exibido).
  Future<Usuario> alterarNome(String nome) async {
    final json = await _api.put(
      '/perfil',
      dados: {'nome': nome},
    ) as Map<String, dynamic>;
    final usuario = Usuario.fromJson(json);
    await _storage.salvarUsuario(usuario.toJson());
    return usuario;
  }

  /// `PUT /perfil/senha`. O back-end derruba as sessões dos outros aparelhos
  /// e devolve um par de tokens novo (mesmo formato do login), que este
  /// aparelho salva para continuar logado.
  ///
  /// Senha atual errada volta como [ApiException] com status 403 (não 401,
  /// para o interceptor não tentar renovar a sessão).
  Future<Usuario> alterarSenha({
    required String senhaAtual,
    required String novaSenha,
  }) async {
    final json = await _api.put(
      '/perfil/senha',
      dados: {'senha_atual': senhaAtual, 'nova_senha': novaSenha},
    ) as Map<String, dynamic>;
    final sessao = SessaoLogin.fromJson(json);
    await _storage.salvarSessao(
      tokenAcesso: sessao.tokenAcesso,
      tokenAtualizacao: sessao.tokenAtualizacao,
      usuario: sessao.usuario.toJson(),
    );
    return sessao.usuario;
  }

  /// `DELETE /perfil`. Apaga a conta e todos os dados no servidor; aqui só
  /// resta apagar os tokens e o usuário salvos no aparelho.
  Future<void> excluirConta(String senha) async {
    await _api.delete('/perfil', dados: {'senha': senha});
    await _storage.limpar();
  }
}
