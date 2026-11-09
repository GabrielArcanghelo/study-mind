import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/cadastro_screen.dart';
import '../../features/auth/presentation/screens/esqueci_senha_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/redefinir_senha_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/chat/presentation/screens/chat_screen.dart';
import '../../features/dashboard/presentation/screens/dominio_materia_screen.dart';
import '../../features/dashboard/presentation/screens/inicio_screen.dart';
import '../../features/desempenho/data/models/filtro_desempenho.dart';
import '../../features/desempenho/presentation/screens/desempenho_screen.dart';
import '../../features/anotacoes/presentation/screens/anotacao_detalhe_screen.dart';
import '../../features/anotacoes/presentation/screens/anotacao_form_screen.dart';
import '../../features/flashcards/presentation/screens/revisao_screen.dart';
import '../../features/materias/presentation/screens/assunto_screen.dart';
import '../../features/materias/presentation/screens/assuntos_screen.dart';
import '../../features/materias/presentation/screens/estudar_screen.dart';
import '../../features/notificacoes/data/models/mensagem_push.dart';
import '../../features/notificacoes/presentation/screens/notificacoes_screen.dart';
import '../../features/perfil/presentation/screens/alterar_email_screen.dart';
import '../../features/perfil/presentation/screens/alterar_senha_screen.dart';
import '../../features/perfil/presentation/screens/perfil_screen.dart';
import '../../features/questionarios/presentation/screens/responder_questionario_screen.dart';
import '../../features/sessoes/data/models/filtro_historico.dart';
import '../../features/sessoes/presentation/screens/agenda_screen.dart';
import '../../features/sessoes/presentation/screens/sessao_form_screen.dart';
import '../../features/sessoes/presentation/screens/sessao_screen.dart';
import '../../features/shell/presentation/shell_screen.dart';
import 'rotas.dart';

/// Decide para onde mandar o usuário conforme o estado de autenticação.
/// Devolve `null` quando ele pode ficar onde está.
///
/// [destinoDoPush] é a tela pedida pelo toque no push que abriu o app.
///
/// Função pura (sem widgets nem providers) para poder ser testada isoladamente.
String? redirecionarPorAuth(
  EstadoAuth estado,
  String localAtual, {
  String? destinoDoPush,
}) {
  final naSplash = localAtual == Rotas.splash;
  final emRotaPublica = Rotas.publicas.contains(localAtual);

  return switch (estado) {
    AuthVerificando() => naSplash ? null : Rotas.splash,
    AuthNaoAutenticado() => emRotaPublica ? null : Rotas.login,
    AuthAutenticado() =>
      naSplash
          ? destinoDoPush ?? Rotas.inicio
          : (emRotaPublica ? Rotas.inicio : null),
  };
}

final routerProvider = Provider<GoRouter>((ref) {
  // O GoRouter não conhece o Riverpod: este ValueNotifier faz a ponte,
  // e a cada mudança no estado de auth o redirect é reavaliado.
  final estadoAuth = ValueNotifier<EstadoAuth>(ref.read(authProvider));
  ref.listen(authProvider, (_, novo) => estadoAuth.value = novo);

  final router = GoRouter(
    initialLocation: Rotas.splash,
    refreshListenable: estadoAuth,
    redirect: (context, state) => redirecionarPorAuth(
      estadoAuth.value,
      state.matchedLocation,
      destinoDoPush: destinoDaUrlDaSplash(state.uri.queryParameters),
    ),
    routes: [
      GoRoute(path: '/', redirect: (_, _) => Rotas.inicio),
      GoRoute(path: Rotas.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: Rotas.login,
        builder: (_, estado) => LoginScreen(
          senhaRedefinida:
              estado.uri.queryParameters[Rotas.parametroSenhaRedefinida] == '1',
        ),
      ),
      GoRoute(path: Rotas.cadastro, builder: (_, _) => const CadastroScreen()),
      GoRoute(
        path: Rotas.esqueciSenha,
        builder: (_, estado) =>
            EsqueciSenhaScreen(emailInicial: _emailDaQuery(estado)),
        routes: [
          GoRoute(
            path: 'codigo',
            // Sem e-mail (link digitado à mão), volta para o pedido do código.
            redirect: (_, estado) =>
                _emailDaQuery(estado) == null ? Rotas.esqueciSenha : null,
            builder: (_, estado) =>
                RedefinirSenhaScreen(email: _emailDaQuery(estado)!),
          ),
        ],
      ),
      // Fora do shell: o Perfil abre por cima das abas, sem a barra inferior.
      GoRoute(
        path: Rotas.perfil,
        builder: (_, _) => const PerfilScreen(),
        routes: [
          GoRoute(path: 'senha', builder: (_, _) => const AlterarSenhaScreen()),
          GoRoute(path: 'email', builder: (_, _) => const AlterarEmailScreen()),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, navigationShell) =>
            ShellScreen(navigationShell: navigationShell),
        branches: [
          _aba(
            Rotas.inicio,
            (_) => const InicioScreen(),
            rotas: [
              GoRoute(
                path: 'materias/:materiaId',
                builder: (_, estado) =>
                    DominioMateriaScreen(materiaId: _id(estado, 'materiaId')),
              ),
              GoRoute(
                path: 'notificacoes',
                builder: (_, _) => const NotificacoesScreen(),
              ),
              GoRoute(
                path: 'desempenho',
                builder: (_, estado) => DesempenhoScreen(
                  filtro: FiltroDesempenho.daQuery(estado.uri.queryParameters),
                ),
              ),
            ],
          ),
          _aba(
            Rotas.estudar,
            (_) => const EstudarScreen(),
            rotas: _rotasDeEstudar(),
          ),
          _aba(
            Rotas.agenda,
            // Com uma rota filha por cima (ex.: a sessão aberta), a URL não
            // tem aba nem filtros: passa `null` para a tela manter os seus.
            (estado) => estado.uri.path == Rotas.agenda
                ? AgendaScreen(
                    abaHistorico:
                        estado.uri.queryParameters['aba'] == Rotas.abaHistorico,
                    filtro: FiltroHistorico.daQuery(estado.uri.queryParameters),
                  )
                : const AgendaScreen(),
            rotas: _rotasDeAgenda(),
          ),
          _aba(
            Rotas.chat,
            (_) => const ChatScreen(),
            rotas: [
              GoRoute(
                path: 'questionarios/:questionarioId',
                builder: (_, estado) => ResponderQuestionarioScreen(
                  questionarioId: _id(estado, 'questionarioId'),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    estadoAuth.dispose();
    router.dispose();
  });
  return router;
});

StatefulShellBranch _aba(
  String caminho,
  Widget Function(GoRouterState estado) tela, {
  List<RouteBase> rotas = const [],
}) {
  return StatefulShellBranch(
    routes: [
      GoRoute(
        path: caminho,
        builder: (_, estado) => tela(estado),
        routes: rotas,
      ),
    ],
  );
}

/// Lê um parâmetro numérico do caminho. Valor inválido vira 0, que o
/// back-end responde com 404 ("não encontrada") e a tela mostra o erro.
int _id(GoRouterState estado, String nome) =>
    int.tryParse(estado.pathParameters[nome] ?? '') ?? 0;

/// Lê um parâmetro numérico opcional da query (`?assunto=5`).
int? _idDaQuery(GoRouterState estado, String nome) =>
    int.tryParse(estado.uri.queryParameters[nome] ?? '');

/// E-mail da query (`?email=`) das telas de recuperação de senha.
String? _emailDaQuery(GoRouterState estado) {
  final email = estado.uri.queryParameters[Rotas.parametroEmail]?.trim();
  return email == null || email.isEmpty ? null : email;
}

/// Telas aninhadas dentro da aba Agenda: nova sessão e sessão (timer).
List<RouteBase> _rotasDeAgenda() {
  return [
    GoRoute(path: 'nova', builder: (_, _) => const SessaoFormScreen()),
    GoRoute(
      path: 'sessoes/:sessaoId',
      builder: (_, estado) => SessaoScreen(sessaoId: _id(estado, 'sessaoId')),
    ),
  ];
}

/// Telas aninhadas dentro da aba Estudar (a barra inferior permanece):
/// matéria → assunto (abas) → anotação, e a revisão de flashcards.
/// Caminhos relativos ao de `/estudar`.
List<RouteBase> _rotasDeEstudar() {
  return [
    GoRoute(
      path: 'revisao',
      builder: (_, estado) => RevisaoScreen(
        materiaId: _idDaQuery(estado, 'materia'),
        assuntoId: _idDaQuery(estado, 'assunto'),
      ),
    ),
    GoRoute(
      path: 'materias/:materiaId',
      builder: (_, estado) =>
          AssuntosScreen(materiaId: _id(estado, 'materiaId')),
      routes: [
        GoRoute(
          path: 'assuntos/:assuntoId',
          builder: (_, estado) => AssuntoScreen(
            materiaId: _id(estado, 'materiaId'),
            assuntoId: _id(estado, 'assuntoId'),
            aba: AbaAssunto.daUrl(estado.uri.queryParameters['aba']),
          ),
          routes: [
            GoRoute(
              path: 'questionarios/:questionarioId',
              builder: (_, estado) => ResponderQuestionarioScreen(
                materiaId: _id(estado, 'materiaId'),
                assuntoId: _id(estado, 'assuntoId'),
                questionarioId: _id(estado, 'questionarioId'),
              ),
            ),
            // "nova" vem antes de ":anotacaoId" para não ser lida como id.
            GoRoute(
              path: 'anotacoes/nova',
              builder: (_, estado) => AnotacaoFormScreen(
                materiaId: _id(estado, 'materiaId'),
                assuntoId: _id(estado, 'assuntoId'),
              ),
            ),
            GoRoute(
              path: 'anotacoes/:anotacaoId',
              builder: (_, estado) => AnotacaoDetalheScreen(
                materiaId: _id(estado, 'materiaId'),
                assuntoId: _id(estado, 'assuntoId'),
                anotacaoId: _id(estado, 'anotacaoId'),
              ),
              routes: [
                GoRoute(
                  path: 'editar',
                  builder: (_, estado) => AnotacaoFormScreen(
                    materiaId: _id(estado, 'materiaId'),
                    assuntoId: _id(estado, 'assuntoId'),
                    anotacaoId: _id(estado, 'anotacaoId'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ];
}
