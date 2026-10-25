import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../dashboard/providers/dashboard_provider.dart';
import '../../notificacoes/providers/notificacoes_provider.dart';

class _Destino {
  const _Destino(this.icone, this.iconeSelecionado, this.rotulo);

  final IconData icone;
  final IconData iconeSelecionado;
  final String rotulo;
}

/// Moldura das 4 abas principais.
///
/// Em telas estreitas (celular) usa a barra de navegação inferior; em telas
/// largas (navegador) usa um menu lateral, que aproveita melhor o espaço.
class ShellScreen extends ConsumerWidget {
  const ShellScreen({super.key, required this.navigationShell});

  /// Fornecido pelo `StatefulShellRoute`: guarda a pilha de cada aba.
  final StatefulNavigationShell navigationShell;

  static const larguraMenuLateral = 600.0;

  static const _destinos = [
    _Destino(Icons.home_outlined, Icons.home, 'Início'),
    _Destino(Icons.school_outlined, Icons.school, 'Estudar'),
    _Destino(Icons.event_outlined, Icons.event, 'Agenda'),
    _Destino(Icons.chat_bubble_outline, Icons.chat_bubble, 'Chat'),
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
    return largura >= larguraMenuLateral
        ? _comMenuLateral(irPara)
        : _comBarraInferior(irPara);
  }

  Widget _comBarraInferior(ValueChanged<int> irPara) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: irPara,
        destinations: [
          for (final destino in _destinos)
            NavigationDestination(
              icon: Icon(destino.icone),
              selectedIcon: Icon(destino.iconeSelecionado),
              label: destino.rotulo,
            ),
        ],
      ),
    );
  }

  Widget _comMenuLateral(ValueChanged<int> irPara) {
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: irPara,
            labelType: NavigationRailLabelType.all,
            destinations: [
              for (final destino in _destinos)
                NavigationRailDestination(
                  icon: Icon(destino.icone),
                  selectedIcon: Icon(destino.iconeSelecionado),
                  label: Text(destino.rotulo),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}
