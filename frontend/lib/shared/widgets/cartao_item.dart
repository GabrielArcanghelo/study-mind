import 'package:flutter/material.dart';

enum _AcaoItem { editar, excluir }

/// Item de lista em forma de card, com menu "Editar / Excluir".
/// O menu só aparece para as ações informadas.
class CartaoItem extends StatelessWidget {
  const CartaoItem({
    super.key,
    required this.titulo,
    required this.aoTocar,
    this.subtitulo,
    this.inicio,
    this.aoEditar,
    this.aoExcluir,
  });

  final String titulo;
  final String? subtitulo;

  /// Widget à esquerda (ex.: bolinha com a cor da matéria).
  final Widget? inicio;
  final VoidCallback aoTocar;
  final VoidCallback? aoEditar;
  final VoidCallback? aoExcluir;

  @override
  Widget build(BuildContext context) {
    final temMenu = aoEditar != null || aoExcluir != null;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: aoTocar,
        leading: inicio,
        title: Text(titulo, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: subtitulo == null
            ? null
            : Text(subtitulo!, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: temMenu
            ? PopupMenuButton<_AcaoItem>(
                tooltip: 'Mais ações',
                onSelected: (acao) => switch (acao) {
                  _AcaoItem.editar => aoEditar?.call(),
                  _AcaoItem.excluir => aoExcluir?.call(),
                },
                itemBuilder: (context) => [
                  if (aoEditar != null)
                    const PopupMenuItem(
                      value: _AcaoItem.editar,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Editar'),
                      ),
                    ),
                  if (aoExcluir != null)
                    const PopupMenuItem(
                      value: _AcaoItem.excluir,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.delete_outline),
                        title: Text('Excluir'),
                      ),
                    ),
                ],
              )
            : const Icon(Icons.chevron_right),
      ),
    );
  }
}
