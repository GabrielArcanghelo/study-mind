import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Único lugar do app que lê e grava os tokens e os dados do usuário logado.
///
/// Usa o armazenamento seguro da plataforma (Keystore no Android,
/// WebCrypto + localStorage cifrado no navegador).
class TokenStorage {
  TokenStorage(this._storage);

  final FlutterSecureStorage _storage;

  static const _chaveTokenAcesso = 'token_acesso';
  static const _chaveTokenAtualizacao = 'token_atualizacao';
  static const _chaveUsuario = 'usuario';

  Future<String?> lerTokenAcesso() => _storage.read(key: _chaveTokenAcesso);

  Future<String?> lerTokenAtualizacao() =>
      _storage.read(key: _chaveTokenAtualizacao);

  /// Dados do usuário como foram recebidos no login (`{id, nome, email}`).
  Future<Map<String, dynamic>?> lerUsuario() async {
    final texto = await _storage.read(key: _chaveUsuario);
    if (texto == null) return null;
    return jsonDecode(texto) as Map<String, dynamic>;
  }

  Future<void> salvarSessao({
    required String tokenAcesso,
    required String tokenAtualizacao,
    required Map<String, dynamic> usuario,
  }) async {
    await _storage.write(key: _chaveTokenAcesso, value: tokenAcesso);
    await _storage.write(key: _chaveTokenAtualizacao, value: tokenAtualizacao);
    await _storage.write(key: _chaveUsuario, value: jsonEncode(usuario));
  }

  Future<void> salvarTokenAcesso(String token) =>
      _storage.write(key: _chaveTokenAcesso, value: token);

  /// Atualiza só os dados do usuário (ex.: nome editado no Perfil), para a
  /// próxima abertura do app já mostrar o valor novo.
  Future<void> salvarUsuario(Map<String, dynamic> usuario) =>
      _storage.write(key: _chaveUsuario, value: jsonEncode(usuario));

  /// Logout local: o back-end não tem rota de logout.
  Future<void> limpar() async {
    await _storage.delete(key: _chaveTokenAcesso);
    await _storage.delete(key: _chaveTokenAtualizacao);
    await _storage.delete(key: _chaveUsuario);
  }
}
