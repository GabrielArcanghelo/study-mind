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
    this.larguraMaxima = larguraPadrao,
    this.margemTopo = _margem,
  }) : centralizado = null;

  /// Um único widget centralizado na altura da tela (carregando, erro, vazio).
  const PaginaAtualizavel.centralizada({
    super.key,
    required this.aoAtualizar,
    required Widget this.centralizado,
    this.larguraMaxima = larguraPadrao,
    this.margemTopo = _margem,
  }) : filhos = null;

  final Future<void> Function() aoAtualizar;
  final List<Widget>? filhos;
  final Widget? centralizado;

  final double larguraMaxima;

  /// Espaço acima do conteúdo (zero quando o topo já tem um `TituloAba`).
  final double margemTopo;

  static const larguraPadrao = 720.0;
  static const _margem = 20.0;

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
            padding: EdgeInsets.fromLTRB(lateral, margemTopo, lateral, 28),
            children: centralizado != null
                ? [
                    SizedBox(
                      height: math.max(
                        0,
                        restricoes.maxHeight - margemTopo - 28,
                      ),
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
