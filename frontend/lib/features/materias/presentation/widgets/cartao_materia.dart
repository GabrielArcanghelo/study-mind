import 'package:flutter/material.dart';

import '../../../../shared/widgets/cartao_item.dart';
import '../../data/models/materia.dart';
import 'avatar_materia.dart';

/// Card de uma matéria na lista: inicial no tom claro da cor e o nome.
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
    return CartaoItem(
      titulo: materia.nome,
      aoTocar: aoTocar,
      aoEditar: aoEditar,
      aoExcluir: aoExcluir,
      inicio: AvatarMateria(nome: materia.nome, cor: materia.cor),
    );
  }
}
