import 'package:flutter/material.dart';

import '../../../../core/theme/cores_study_mind.dart';

/// Um item da navegação principal.
class DestinoNavegacao {
  const DestinoNavegacao(this.icone, this.rotulo, {this.ia = false});

  final IconData icone;
  final String rotulo;

  /// Ícone sempre violeta (recurso de IA).
  final bool ia;
}

/// Barra inferior do celular: fundo branco com borda superior; o item ativo
/// tem o ícone numa pílula `primariaSuave` e o rótulo em azul 700.
///
/// Usa o `NavigationBar` do Material (acessibilidade e teclado prontos), com
/// o visual vindo do `navigationBarTheme` do tema.
class BarraNavegacao extends StatelessWidget {
  const BarraNavegacao({
    super.key,
    required this.destinos,
    required this.indiceAtual,
    required this.aoSelecionar,
  });

  final List<DestinoNavegacao> destinos;
  final int indiceAtual;
  final ValueChanged<int> aoSelecionar;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.superficie,
        border: Border(top: BorderSide(color: c.borda)),
      ),
      child: NavigationBar(
        selectedIndex: indiceAtual,
        onDestinationSelected: aoSelecionar,
        destinations: [
          for (final destino in destinos)
            NavigationDestination(
              icon: Icon(destino.icone, color: destino.ia ? c.ia : null),
              selectedIcon: Icon(
                destino.icone,
                color: destino.ia ? c.ia : c.primaria,
              ),
              label: destino.rotulo,
            ),
        ],
      ),
    );
  }
}
