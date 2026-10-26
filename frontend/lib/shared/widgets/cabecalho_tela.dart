import 'package:flutter/material.dart';

import '../../core/theme/app_icones.dart';
import '../../core/theme/cores_study_mind.dart';
import 'botao_icone.dart';

/// Topo das telas internas: botão quadrado de voltar à esquerda e o título
/// (`titleLarge`). Sem fundo próprio e sem elevação.
///
/// [sobrelinha] mostra um texto pequeno acima do título (ex.: o nome da
/// matéria, na cor dela, nas telas de assunto).
class CabecalhoTela extends StatelessWidget implements PreferredSizeWidget {
  const CabecalhoTela({
    super.key,
    this.titulo,
    this.sobrelinha,
    this.corSobrelinha,
    this.subtitulo,
    this.acoes = const [],
    this.inferior,
    this.mostrarVoltar = true,
    this.aoVoltar,
    this.iconeVoltar,
  });

  final String? titulo;
  final String? sobrelinha;
  final Color? corSobrelinha;

  /// Texto pequeno abaixo do título (ex.: "10 questões").
  final String? subtitulo;
  final List<Widget> acoes;

  /// Fica logo abaixo do título (ex.: `SeletorAbas`).
  final PreferredSizeWidget? inferior;
  final bool mostrarVoltar;
  final VoidCallback? aoVoltar;

  /// Troca a seta pelo "x" (telas de formulário em tela cheia).
  final IconData? iconeVoltar;

  static const _altura = 68.0;

  @override
  Size get preferredSize =>
      Size.fromHeight(_altura + (inferior?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final podeVoltar =
        mostrarVoltar && (aoVoltar != null || Navigator.of(context).canPop());
    final sobrelinha = this.sobrelinha;
    final titulo = this.titulo;

    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: _altura,
      titleSpacing: podeVoltar ? 8 : 20,
      leadingWidth: podeVoltar ? 68 : 0,
      leading: podeVoltar
          ? Padding(
              padding: const EdgeInsets.only(left: 18),
              child: Center(
                child: BotaoIcone(
                  icone: iconeVoltar ?? AppIcones.voltar,
                  dica: 'Voltar',
                  aoPressionar:
                      aoVoltar ?? () => Navigator.of(context).maybePop(),
                ),
              ),
            )
          : null,
      title: titulo == null
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (sobrelinha != null)
                  Text(
                    sobrelinha,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tema.textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: corSobrelinha ?? c.textoSuave,
                    ),
                  ),
                Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tema.textTheme.titleLarge,
                ),
                if (subtitulo != null)
                  Text(
                    subtitulo!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tema.textTheme.bodySmall,
                  ),
              ],
            ),
      actions: [...acoes, const SizedBox(width: 14)],
      bottom: inferior,
    );
  }
}

/// Título das abas raiz (Início, Estudar, Agenda...), sem AppBar:
/// `headlineMedium` alinhado à esquerda, com sobrelinha opcional (a data) e
/// ações à direita.
class TituloAba extends StatelessWidget {
  const TituloAba({
    super.key,
    required this.titulo,
    this.sobrelinha,
    this.acoes = const [],
    this.padding = const EdgeInsets.fromLTRB(20, 20, 20, 12),
  });

  final String titulo;
  final String? sobrelinha;
  final List<Widget> acoes;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final sobrelinha = this.sobrelinha;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (sobrelinha != null)
                  Text(
                    sobrelinha,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: context.coresSM.textoSuave,
                    ),
                  ),
                Semantics(
                  header: true,
                  child: Text(titulo, style: tema.textTheme.headlineMedium),
                ),
              ],
            ),
          ),
          for (final acao in acoes) ...[const SizedBox(width: 8), acao],
        ],
      ),
    );
  }
}
