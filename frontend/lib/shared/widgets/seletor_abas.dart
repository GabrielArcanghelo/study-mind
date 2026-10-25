import 'package:flutter/material.dart';

import '../../core/theme/app_cores.dart';
import '../../core/theme/app_medidas.dart';
import '../../core/theme/cores_study_mind.dart';

/// Seletor de abas segmentado (fundo `abasFundo`, padding 4, aba ativa
/// branca com sombra leve, altura 40). Substitui o `TabBar` sublinhado.
///
/// Por dentro continua sendo um `TabBar`: funciona com o mesmo
/// `TabController` (deslizar, teclado, leitor de tela) e só muda o visual.
class SeletorAbas extends StatelessWidget implements PreferredSizeWidget {
  const SeletorAbas({
    super.key,
    required this.abas,
    this.controller,
    this.margem = const EdgeInsets.fromLTRB(20, 4, 20, 12),
  });

  final List<String> abas;
  final TabController? controller;
  final EdgeInsets margem;

  static const _altura = 40.0;
  static const _padding = 4.0;

  @override
  Size get preferredSize =>
      Size.fromHeight(_altura + 2 * _padding + margem.vertical);

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final texto = Theme.of(context).textTheme.titleSmall;
    return Padding(
      padding: margem,
      child: Container(
        height: _altura + 2 * _padding,
        padding: const EdgeInsets.all(_padding),
        decoration: BoxDecoration(
          color: c.abasFundo,
          borderRadius: BorderRadius.circular(AppRaios.abasFora),
        ),
        child: TabBar(
          controller: controller,
          dividerHeight: 0,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            color: c.abaAtiva,
            borderRadius: BorderRadius.circular(AppRaios.abasDentro),
            boxShadow: [
              BoxShadow(
                color: c.sombraAba,
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          labelColor: c.tinta,
          unselectedLabelColor: c.texto2,
          labelStyle: texto?.copyWith(fontWeight: FontWeight.w700),
          unselectedLabelStyle: texto,
          overlayColor: const WidgetStatePropertyAll(AppCores.transparente),
          splashBorderRadius: BorderRadius.circular(AppRaios.abasDentro),
          labelPadding: EdgeInsets.zero,
          tabs: [
            for (final aba in abas) Tab(height: _altura, text: aba),
          ],
        ),
      ),
    );
  }
}
