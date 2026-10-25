import 'package:flutter/material.dart';

import '../../../../shared/widgets/cartao_item.dart';
import '../../data/models/materia.dart';
import 'seletor_cor.dart';

/// Card de uma matéria na lista: bolinha com a cor (ou inicial) e o nome.
class CartaoMateria extends StatelessWidget {
  const CartaoMateria({
    super.key,
    required this.materia,
    required this.aoTocar,
    required this.aoEditar,
    required this.aoExcluir,
  });

  final Materia materia;
  final VoidCallback aoTocar;
  final VoidCallback aoEditar;
  final VoidCallback aoExcluir;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final cor = corDeHex(materia.cor);
    final fundo = cor ?? cores.primaryContainer;
    // Escolhe texto claro ou escuro conforme o fundo, para manter o contraste.
    final textoSobreFundo = cor == null
        ? cores.onPrimaryContainer
        : (ThemeData.estimateBrightnessForColor(cor) == Brightness.dark
              ? Colors.white
              : Colors.black87);
    final nome = materia.nome.trim();

    return CartaoItem(
      titulo: materia.nome,
      aoTocar: aoTocar,
      aoEditar: aoEditar,
      aoExcluir: aoExcluir,
      inicio: CircleAvatar(
        backgroundColor: fundo,
        foregroundColor: textoSobreFundo,
        child: Text(nome.isEmpty ? '?' : nome[0].toUpperCase()),
      ),
    );
  }
}
