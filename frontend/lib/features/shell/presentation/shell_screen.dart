import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_icones.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../notificacoes/providers/notificacoes_provider.dart';
import 'widgets/barra_navegacao.dart';
import 'widgets/menu_lateral.dart';

/// Moldura das 4 abas principais.
///
/// Em telas estreitas (celular) usa a barra de navegação inferior; em telas
/// largas (navegador) usa o menu lateral com rótulos, que aproveita melhor o
/// espaço.
class ShellScreen extends ConsumerWidget {
  const ShellScreen({super.key, required this.navigationShell});

  /// Fornecido pelo `StatefulShellRoute`: guarda a pilha de cada aba.
  final StatefulNavigationShell navigationShell;

  static const larguraMenuLateral = 600.0;

  /// O Assistente (IA) é sempre violeta, mesmo inativo.
  static const destinos = [
    DestinoNavegacao(AppIcones.inicio, 'Início'),
    DestinoNavegacao(AppIcones.estudar, 'Estudar'),
    DestinoNavegacao(AppIcones.agenda, 'Agenda'),
    DestinoNavegacao(AppIcones.assistente, 'Assistente', ia: true),
  ];

  static const _indiceInicio = 0;

  void _irPara(WidgetRef ref, int indice) {
    // As abas ficam vivas em segundo plano (indexedStack), então o dashboard
    // não se recarregaria sozinho depois de uma revisão ou questionário.
    // Recarregar aqui, num lugar só, cobre tudo o que muda domínio e sequência.
    if (indice == _indiceInicio) {
      ref.invalidate(dashboardProvider);
      // O contador do sino também: pode ter chegado notificação (ou ter sido
      // lida em outro aparelho) desde a última vez.
      ref.invalidate(listaNotificacoesProvider);
    }

    // Tocar na aba já aberta volta para a raiz dela.
    navigationShell.goBranch(
      indice,
      initialLocation: indice == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final largura = MediaQuery.sizeOf(context).width;
    void irPara(int indice) => _irPara(ref, indice);
    final atual = navigationShell.currentIndex;

    if (largura >= larguraMenuLateral) {
      return Scaffold(
        body: Row(
          children: [
            MenuLateral(
              destinos: destinos,
              indiceAtual: atual,
              aoSelecionar: irPara,
            ),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: BarraNavegacao(
        destinos: destinos,
        indiceAtual: atual,
        aoSelecionar: irPara,
      ),
    );
  }
}
