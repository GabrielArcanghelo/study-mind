import 'package:flutter/material.dart';

import '../../core/theme/cores_study_mind.dart';

/// Abre uma folha inferior no padrão do design: raio 28 em cima, alça
/// 40×5 e padding 20–24. Usada em filtros, "Estudar agora", gerar com IA
/// e nova conversa.
Future<T?> mostrarFolhaInferior<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool rolavel = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: rolavel,
    useSafeArea: true,
    showDragHandle: false,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (context) => FolhaInferior(child: builder(context)),
  );
}

/// Moldura da folha: alça no topo e o conteúdo com padding lateral.
class FolhaInferior extends StatelessWidget {
  const FolhaInferior({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(22, 0, 22, 22),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Sobe junto com o teclado.
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AlcaFolha(),
          Flexible(
            child: Padding(padding: padding, child: child),
          ),
        ],
      ),
    );
  }
}

/// Alça (40×5) do topo das folhas inferiores.
class AlcaFolha extends StatelessWidget {
  const AlcaFolha({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 10, bottom: 14),
        width: 40,
        height: 5,
        decoration: BoxDecoration(
          color: context.coresSM.alca,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}
