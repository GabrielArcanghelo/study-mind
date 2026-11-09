import '../../../core/api/api_client.dart';
import '../../../core/armazenamento/token_storage.dart';
import '../../auth/data/models/sessao_login.dart';
import '../../auth/data/models/usuario.dart';

/// Único ponto da feature de perfil que conversa com a API (`/perfil`).
///
/// Também mantém os dados salvos no aparelho em dia: o nome e o e-mail novos, os tokens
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

  /// `PUT /perfil`. Só o nome (o e-mail tem fluxo próprio, com código).
  Future<Usuario> alterarNome(String nome) async {
    final json = await _api.put(
      '/perfil',
      dados: {'nome': nome},
    ) as Map<String, dynamic>;
    final usuario = Usuario.fromJson(json);
    await _storage.salvarUsuario(usuario.toJson());
    return usuario;
  }

  /// `POST /perfil/email/codigo`. Confere a senha atual e envia um código de
  /// 6 dígitos ao e-mail novo. Devolve a mensagem do back-end.
  ///
  /// Erros esperados (como [ApiException]): 403 senha errada, 409 e-mail de
  /// outra conta, 429 pedido com menos de 1 minuto do anterior.
  Future<String> pedirCodigoTrocaEmail({
    required String novoEmail,
    required String senhaAtual,
  }) async {
    final json = await _api.post(
      '/perfil/email/codigo',
      dados: {'novo_email': novoEmail, 'senha_atual': senhaAtual},
    ) as Map<String, dynamic>;
    return json['mensagem'] as String;
  }

  /// `PUT /perfil/email`. Confirma o código e troca o e-mail. Os tokens
  /// continuam valendo (o back-end identifica o aluno pelo id), então só o
  /// usuário salvo no aparelho é atualizado.
  Future<Usuario> confirmarTrocaEmail(String codigo) async {
    final json = await _api.put(
      '/perfil/email',
      dados: {'codigo': codigo},
    ) as Map<String, dynamic>;
    final usuario = Usuario.fromJson(json['usuario'] as Map<String, dynamic>);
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
