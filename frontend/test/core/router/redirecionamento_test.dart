import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/router/app_router.dart';
import 'package:study_mind/core/router/rotas.dart';
import 'package:study_mind/features/auth/data/models/usuario.dart';
import 'package:study_mind/features/auth/providers/auth_provider.dart';

void main() {
  const autenticado = AuthAutenticado(
    Usuario(id: 1, nome: 'Maria', email: 'm@e.com'),
  );

  test('enquanto verifica, tudo vai para a Splash', () {
    expect(
      redirecionarPorAuth(const AuthVerificando(), Rotas.chat),
      Rotas.splash,
    );
    expect(redirecionarPorAuth(const AuthVerificando(), Rotas.splash), isNull);
  });

  test('sem login, só login e cadastro são permitidos', () {
    const estado = AuthNaoAutenticado();
    expect(redirecionarPorAuth(estado, Rotas.inicio), Rotas.login);
    expect(redirecionarPorAuth(estado, Rotas.splash), Rotas.login);
    expect(redirecionarPorAuth(estado, Rotas.login), isNull);
    expect(redirecionarPorAuth(estado, Rotas.cadastro), isNull);
  });

  test('sem login, as telas de recuperação de senha são permitidas', () {
    const estado = AuthNaoAutenticado();
    expect(redirecionarPorAuth(estado, Rotas.esqueciSenha), isNull);
    expect(redirecionarPorAuth(estado, Rotas.redefinirSenha), isNull);
  });

  test('logado, as telas de recuperação de senha levam ao Início', () {
    expect(redirecionarPorAuth(autenticado, Rotas.esqueciSenha), Rotas.inicio);
    expect(
      redirecionarPorAuth(autenticado, Rotas.redefinirSenha),
      Rotas.inicio,
    );
  });

  test('links da recuperação de senha levam o e-mail na query', () {
    expect(
      Rotas.redefinirSenhaPara('ana+1@teste.com'),
      '/esqueci-senha/codigo?email=ana%2B1%40teste.com',
    );
    expect(Rotas.esqueciSenhaCom(''), '/esqueci-senha');
    expect(Rotas.loginSenhaRedefinida, '/login?senha_redefinida=1');
  });

  test('logado, sai da Splash/login/cadastro para o Início', () {
    expect(redirecionarPorAuth(autenticado, Rotas.splash), Rotas.inicio);
    expect(redirecionarPorAuth(autenticado, Rotas.login), Rotas.inicio);
    expect(redirecionarPorAuth(autenticado, Rotas.cadastro), Rotas.inicio);
    expect(redirecionarPorAuth(autenticado, Rotas.agenda), isNull);
  });

  group('toque no push com o app fechado', () {
    final destino = Rotas.sessao(12);

    test('espera na Splash enquanto verifica', () {
      expect(
        redirecionarPorAuth(
          const AuthVerificando(),
          Rotas.splash,
          destinoDoPush: destino,
        ),
        isNull,
      );
    });

    test('logado, sai da Splash para o destino', () {
      expect(
        redirecionarPorAuth(autenticado, Rotas.splash, destinoDoPush: destino),
        destino,
      );
    });

    test('sem login, vai para o login', () {
      expect(
        redirecionarPorAuth(
          const AuthNaoAutenticado(),
          Rotas.splash,
          destinoDoPush: destino,
        ),
        Rotas.login,
      );
    });

    test('o destino só vale na Splash', () {
      expect(
        redirecionarPorAuth(autenticado, Rotas.agenda, destinoDoPush: destino),
        isNull,
      );
      expect(
        redirecionarPorAuth(autenticado, Rotas.login, destinoDoPush: destino),
        Rotas.inicio,
      );
    });
  });

  test('o Perfil exige login; logado, abre normalmente', () {
    const deslogado = AuthNaoAutenticado();
    expect(redirecionarPorAuth(deslogado, Rotas.perfil), Rotas.login);
    expect(redirecionarPorAuth(deslogado, Rotas.alterarSenha), Rotas.login);
    expect(redirecionarPorAuth(autenticado, Rotas.perfil), isNull);
    expect(redirecionarPorAuth(autenticado, Rotas.alterarSenha), isNull);
  });
}
