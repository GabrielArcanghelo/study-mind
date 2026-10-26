import 'package:flutter/material.dart';

import '../../core/theme/app_icones.dart';
import '../../core/theme/app_medidas.dart';
import '../../core/theme/cores_study_mind.dart';

enum _AcaoItem { editar, excluir }

/// Cartão de lista do design: fundo branco, borda, raio 18, padding 14–16,
/// ícone/avatar à esquerda, conteúdo e ação à direita (menu "Editar /
/// Excluir", ou uma seta quando não há menu).
class CartaoItem extends StatelessWidget {
  const CartaoItem({
    super.key,
    required this.titulo,
    required this.aoTocar,
    this.subtitulo,
    this.inicio,
    this.fim,
    this.aoEditar,
    this.aoExcluir,
  });

  final String titulo;
  final String? subtitulo;

  /// Widget à esquerda (ex.: ícone no tom da cor da matéria).
  final Widget? inicio;

  /// Conteúdo extra à direita, antes do menu (ex.: chip de percentual).
  final Widget? fim;
  final VoidCallback aoTocar;
  final VoidCallback? aoEditar;
  final VoidCallback? aoExcluir;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final temMenu = aoEditar != null || aoExcluir != null;
    final inicio = this.inicio;
    final fim = this.fim;
    final subtitulo = this.subtitulo;

    return Card(
      child: InkWell(
        onTap: aoTocar,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 14, temMenu ? 4 : 14, 14),
            child: Row(
              children: [
                if (inicio != null) ...[inicio, const SizedBox(width: 14)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        titulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.titleMedium,
                      ),
                      if (subtitulo != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tema.textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                if (fim != null) ...[const SizedBox(width: 10), fim],
                if (temMenu)
                  _MenuAcoes(aoEditar: aoEditar, aoExcluir: aoExcluir)
                else
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(
                      AppIcones.avancar,
                      size: 20,
                      color: c.textoSuave,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuAcoes extends StatelessWidget {
  const _MenuAcoes({this.aoEditar, this.aoExcluir});

  final VoidCallback? aoEditar;
  final VoidCallback? aoExcluir;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    return PopupMenuButton<_AcaoItem>(
      tooltip: 'Mais ações',
      icon: Icon(AppIcones.maisAcoes, size: 20, color: c.textoSuave),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRaios.campo),
        side: BorderSide(color: c.borda),
      ),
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
              leading: Icon(AppIcones.editar, size: 20),
              title: Text('Editar'),
            ),
          ),
        if (aoExcluir != null)
          PopupMenuItem(
            value: _AcaoItem.excluir,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(AppIcones.excluir, size: 20, color: c.erroTexto),
              title: Text('Excluir', style: TextStyle(color: c.erroTexto)),
            ),
          ),
      ],
    );
  }
}
