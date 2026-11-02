import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_providers.dart';
import 'package:study_mind/core/router/rotas.dart';
import 'package:study_mind/features/auth/data/auth_repository.dart';
import 'package:study_mind/features/auth/providers/auth_provider.dart';
import 'package:study_mind/features/notificacoes/data/dispositivos_repository.dart';
import 'package:study_mind/features/notificacoes/data/models/mensagem_push.dart';
import 'package:study_mind/features/notificacoes/data/models/notificacao.dart';
import 'package:study_mind/features/notificacoes/data/notificacoes_repository.dart';
import 'package:study_mind/features/notificacoes/providers/notificacoes_provider.dart';
import 'package:study_mind/features/notificacoes/providers/push_provider.dart';

import '../../helpers/fakes.dart';
import 'provedor_falso.dart';

const _usuario = {'id': 1, 'nome': 'Ana', 'email': 'ana@teste.com'};
const _lembrete = MensagemPush(
  tipo: TipoNotificacao.lembrete,
  idSessao: 12,
  titulo: 'Sua sessão começa em 10 min',
  corpo: 'Revisar frações',
);

class _Cenario {
  _Cenario({
    required this.container,
    required this.adaptador,
    required this.storage,
    required this.provedor,
    required this.destinos,
  });

  final ProviderContainer container;
  final AdaptadorFalso adaptador;
  final TokenStorageFalso storage;
  final ProvedorPushFalso provedor;
  final List<String> destinos;

  Iterable<RequestOptions> requisicoes(String metodo, String caminho) =>
      adaptador.requisicoes.where(
        (r) => r.method == metodo && r.path == caminho,
      );

  /// Quantas vezes a lista de notificações (que alimenta o sino) foi buscada.
  int get buscasDaLista => requisicoes('GET', '/notificacoes').length;
}

_Cenario _montar({
  bool logado = true,
  ProvedorPushFalso? provedor,
  Future<RespostaFalsa> Function(RequestOptions)? responder,
}) {
  final push = provedor ?? ProvedorPushFalso();
  final adaptador = AdaptadorFalso(
    responder ??
        (opcoes) async => opcoes.path == '/notificacoes'
            ? const RespostaFalsa(200, <Object>[])
            : const RespostaFalsa(200, {'id': 1, 'plataforma': 'web'}),
  );
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  final api = ApiClient(dio);
  final storage = TokenStorageFalso(
    tokenAcesso: logado ? 'acesso' : null,
    tokenAtualizacao: logado ? 'refresh' : null,
    usuario: logado ? _usuario : null,
  );
  final destinos = <String>[];
  final container = ProviderContainer.test(
    overrides: [
      tokenStorageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(AuthRepository(api, storage)),
      dispositivosRepositoryProvider.overrideWithValue(
        DispositivosRepository(api),
      ),
      notificacoesRepositoryProvider.overrideWithValue(
        NotificacoesRepository(api),
      ),
      intervaloNotificacoesProvider.overrideWithValue(null),
      provedorTokenPushProvider.overrideWithValue(push),
      navegarPeloPushProvider.overrideWithValue(destinos.add),
    ],
  );
  return _Cenario(
    container: container,
    adaptador: adaptador,
    storage: storage,
    provedor: push,
    destinos: destinos,
  );
}

/// Liga o push e espera a sessão salva ser restaurada.
Future<void> _ligar(_Cenario cenario) async {
  cenario.container.listen(pushProvider, (_, _) {});
  await _assentar();
}

Future<void> _assentar() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('registro do aparelho', () {
    test('ao abrir com sessão salva, registra o aparelho', () async {
      final cenario = _montar();

      await _ligar(cenario);

      final registro = cenario.requisicoes('POST', '/dispositivos').single;
      expect((registro.data as Map)['token_fcm'], 'fid-1');
    });

    test('sem sessão, nada vai à rede', () async {
      final cenario = _montar(logado: false);

      await _ligar(cenario);

      expect(cenario.adaptador.requisicoes, isEmpty);
      expect(cenario.provedor.vezesApagado, 0);
    });

    test('ao entrar, registra o aparelho', () async {
      final cenario = _montar(
        logado: false,
        responder: (opcoes) async => opcoes.path == '/auth/login'
            ? const RespostaFalsa(200, {
                'token_acesso': 'a',
                'token_atualizacao': 'r',
                'usuario': _usuario,
              })
            : const RespostaFalsa(200, {'id': 1}),
      );
      await _ligar(cenario);

      await cenario.container
          .read(authProvider.notifier)
          .entrar(email: 'ana@teste.com', senha: 'segredo123');
      await _assentar();

      expect(cenario.requisicoes('POST', '/dispositivos'), hasLength(1));
    });

    test('dados do perfil atualizados não registram de novo', () async {
      final cenario = _montar();
      await _ligar(cenario);
      final estado =
          cenario.container.read(authProvider) as AuthAutenticado;

      cenario.container
          .read(authProvider.notifier)
          .usuarioAtualizado(estado.usuario);
      await _assentar();

      expect(cenario.requisicoes('POST', '/dispositivos'), hasLength(1));
    });

    test('falha ao registrar não derruba nada', () async {
      final cenario = _montar(
        responder: (_) async => const RespostaFalsa(500, {'erro': 'Erro.'}),
      );

      await _ligar(cenario);

      expect(cenario.container.read(authProvider), isA<AuthAutenticado>());
    });

    test('token renovado é reenviado se houver sessão', () async {
      final cenario = _montar();
      await _ligar(cenario);

      cenario.provedor.token = 'fid-2';
      cenario.provedor.renovacoes.add('fid-2');
      await _assentar();

      final registros = cenario.requisicoes('POST', '/dispositivos');
      expect(registros, hasLength(2));
      expect((registros.last.data as Map)['token_fcm'], 'fid-2');
    });
  });

  group('saída', () {
    test('sair: DELETE com a sessão ainda salva, depois limpa', () async {
      String? tokenNoDelete;
      late _Cenario cenario;
      cenario = _montar(
        responder: (opcoes) async {
          if (opcoes.method == 'DELETE') {
            tokenNoDelete = cenario.storage.tokenAcesso;
            return const RespostaFalsa(204);
          }
          return const RespostaFalsa(200, {'id': 1});
        },
      );
      await _ligar(cenario);

      await cenario.container.read(authProvider.notifier).sair();
      await _assentar();

      expect(tokenNoDelete, 'acesso');
      expect(cenario.storage.tokenAcesso, isNull);
      expect(cenario.provedor.vezesApagado, 1); // sem apagar duas vezes
      expect(cenario.container.read(authProvider), isA<AuthNaoAutenticado>());
    });

    test('sair com o servidor fora do ar: sai mesmo assim', () async {
      final cenario = _montar(
        responder: (_) async => const RespostaFalsa(500, {'erro': 'Erro.'}),
      );
      await _ligar(cenario);

      await cenario.container.read(authProvider.notifier).sair();

      expect(cenario.storage.tokenAcesso, isNull);
      expect(cenario.container.read(authProvider), isA<AuthNaoAutenticado>());
    });

    test('sessão expirada: só invalida o token, sem chamar a API', () async {
      final cenario = _montar();
      await _ligar(cenario);

      cenario.container
          .read(eventosSessaoProvider)
          .notificarExpiracao(AuthNotifier.mensagemSenhaAlterada);
      await _assentar();

      expect(cenario.provedor.vezesApagado, 1);
      expect(cenario.requisicoes('DELETE', '/dispositivos'), isEmpty);
    });

    test('conta excluída: só invalida o token', () async {
      final cenario = _montar();
      await _ligar(cenario);

      cenario.container.read(authProvider.notifier).contaExcluida();
      await _assentar();

      expect(cenario.provedor.vezesApagado, 1);
      expect(cenario.requisicoes('DELETE', '/dispositivos'), isEmpty);
    });
  });

  group('mensagens e toques', () {
    test('mensagem com o app aberto atualiza a lista do sino', () async {
      final cenario = _montar();
      await _ligar(cenario);
      cenario.container.listen(listaNotificacoesProvider, (_, _) {});
      await _assentar();
      final antes = cenario.buscasDaLista;

      cenario.provedor.mensagensRecebidas.add(_lembrete);
      await _assentar();

      expect(cenario.buscasDaLista, antes + 1);
    });

    test('toque na notificação abre a tela certa', () async {
      final cenario = _montar();
      await _ligar(cenario);

      cenario.provedor.aberturasRecebidas.add(_lembrete);
      await _assentar();

      expect(cenario.destinos, [Rotas.sessao(12)]);
    });

    test('toque que abriu o app fechado abre a tela certa, uma vez', () async {
      final cenario = _montar(provedor: ProvedorPushFalso(abertura: _lembrete));

      await _ligar(cenario);

      expect(cenario.destinos, [Rotas.sessao(12)]);
    });

    test('sem sessão, mensagem e toque são ignorados', () async {
      final cenario = _montar(logado: false);
      await _ligar(cenario);

      cenario.provedor.mensagensRecebidas.add(_lembrete);
      cenario.provedor.aberturasRecebidas.add(_lembrete);
      await _assentar();

      expect(cenario.destinos, isEmpty);
      expect(cenario.buscasDaLista, 0);
    });
  });

  group('ativarPushProvider', () {
    test('concedida: registra o aparelho', () async {
      final cenario = _montar(logado: false);

      await cenario.container.read(ativarPushProvider)();

      expect(cenario.requisicoes('POST', '/dispositivos'), hasLength(1));
    });
  });

  testWidgets('mensagem com o app aberto mostra o aviso com "Ver"', (
    tester,
  ) async {
    final cenario = _montar();
    addTearDown(cenario.container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: cenario.container,
        child: MaterialApp(
          scaffoldMessengerKey: chaveMensageiroApp,
          home: Consumer(
            builder: (_, ref, _) {
              ref.watch(pushProvider);
              return const Scaffold();
            },
          ),
        ),
      ),
    );
    await tester.pump();

    cenario.provedor.mensagensRecebidas.add(_lembrete);
    await tester.pump();
    await tester.pumpAndSettle(); // espera a animação de entrada do aviso

    expect(find.text('Sua sessão começa em 10 min'), findsOneWidget);
    expect(find.text('Revisar frações'), findsOneWidget);

    await tester.tap(find.text('Ver'));
    expect(cenario.destinos, [Rotas.sessao(12)]);
  });
}
