import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Página rolável com "puxar para atualizar" em **qualquer** estado.
///
/// O `RefreshIndicator` só funciona sobre algo rolável. Por isso até o
/// carregando, o erro e o estado vazio ficam dentro de um `ListView` que
/// sempre rola ([AlwaysScrollableScrollPhysics]).
///
/// Em telas largas (navegador) o conteúdo fica limitado a [larguraMaxima],
/// centralizado, mas a rolagem continua ocupando a largura toda.
class PaginaAtualizavel extends StatelessWidget {
  /// Conteúdo em lista (os dados).
  const PaginaAtualizavel({
    super.key,
    required this.aoAtualizar,
    required List<Widget> this.filhos,
  }) : centralizado = null;

  /// Um único widget centralizado na altura da tela (carregando, erro, vazio).
  const PaginaAtualizavel.centralizada({
    super.key,
    required this.aoAtualizar,
    required Widget this.centralizado,
  }) : filhos = null;

  final Future<void> Function() aoAtualizar;
  final List<Widget>? filhos;
  final Widget? centralizado;

  static const larguraMaxima = 720.0;
  static const _margem = 16.0;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: aoAtualizar,
      child: LayoutBuilder(
        builder: (context, restricoes) {
          final lateral = math.max(
            _margem,
            (restricoes.maxWidth - larguraMaxima) / 2,
          );
          final centralizado = this.centralizado;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: lateral,
              vertical: _margem,
            ),
            children: centralizado != null
                ? [
                    SizedBox(
                      height: math.max(0, restricoes.maxHeight - 2 * _margem),
                      child: centralizado,
                    ),
                  ]
                : filhos!,
          );
        },
      ),
    );
  }
}
