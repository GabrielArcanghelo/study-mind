import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/features/auth/data/models/sessao_login.dart';
import 'package:study_mind/features/auth/data/models/usuario.dart';

void main() {
  const jsonUsuario = {
    'id': 7,
    'nome': 'Maria da Silva',
    'email': 'maria@exemplo.com',
  };

  group('Usuario', () {
    test('fromJson lê os campos do back-end', () {
      final usuario = Usuario.fromJson(jsonUsuario);

      expect(usuario.id, 7);
      expect(usuario.nome, 'Maria da Silva');
      expect(usuario.email, 'maria@exemplo.com');
    });

    test('toJson devolve o mesmo formato recebido', () {
      expect(Usuario.fromJson(jsonUsuario).toJson(), jsonUsuario);
    });

    test('primeiroNome ignora espaços extras', () {
      const usuario = Usuario(id: 1, nome: '  Ana   Paula ', email: 'a@b.c');
      expect(usuario.primeiroNome, 'Ana');
    });
  });

  test('SessaoLogin.fromJson lê a resposta de /auth/login', () {
    final sessao = SessaoLogin.fromJson({
      'token_acesso': 'acesso',
      'token_atualizacao': 'atualizacao',
      'usuario': jsonUsuario,
    });

    expect(sessao.tokenAcesso, 'acesso');
    expect(sessao.tokenAtualizacao, 'atualizacao');
    expect(sessao.usuario.id, 7);
  });
}
