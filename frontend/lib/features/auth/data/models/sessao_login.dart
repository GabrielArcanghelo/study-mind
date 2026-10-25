import 'usuario.dart';

/// Resposta de `POST /auth/login`:
/// `{"token_acesso", "token_atualizacao", "usuario": {...}}`.
class SessaoLogin {
  const SessaoLogin({
    required this.tokenAcesso,
    required this.tokenAtualizacao,
    required this.usuario,
  });

  factory SessaoLogin.fromJson(Map<String, dynamic> json) => SessaoLogin(
    tokenAcesso: json['token_acesso'] as String,
    tokenAtualizacao: json['token_atualizacao'] as String,
    usuario: Usuario.fromJson(json['usuario'] as Map<String, dynamic>),
  );

  final String tokenAcesso;
  final String tokenAtualizacao;
  final Usuario usuario;
}
