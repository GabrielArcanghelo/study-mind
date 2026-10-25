import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/utils/datas.dart';
import '../../../../shared/widgets/folha_inferior.dart';
import '../../data/models/filtro_historico.dart';
import '../../providers/sessoes_provider.dart';
import 'folha_filtros_historico.dart';

/// Barra compacta do histórico: botão "Filtros" (abre a folha inferior) e
/// os filtros ativos como chips removíveis (✕). Sem filtros, mostra atalhos
/// para o período e a matéria, que também abrem a folha.
///
/// Não guarda estado: cada mudança devolve um novo [FiltroHistorico] em
/// [aoMudar], e quem chama o grava na URL.
class BarraFiltrosHistorico extends StatelessWidget {
  const BarraFiltrosHistorico({
    super.key,
    required this.filtro,
    required this.catalogo,
    required this.aoMudar,
    required this.hoje,
  });

  final FiltroHistorico filtro;

  /// `null` enquanto carrega (ou se falhou): o filtro de matéria fica
  /// desabilitado, mas o resto continua funcionando.
  final CatalogoAssuntos? catalogo;
  final ValueChanged<FiltroHistorico> aoMudar;
  final DataCalendario hoje;

  void _abrirFolha(BuildContext context) {
    mostrarFolhaInferior<void>(
      context,
      builder: (_) => FolhaFiltrosHistorico(
        filtro: filtro,
        catalogo: catalogo,
        hoje: hoje,
        aoMudar: aoMudar,
      ),
    );
  }

  int get _ativos => [
    filtro.materiaId != null,
    filtro.status != null,
    filtro.periodo != FiltroHistorico.periodoPadrao,
  ].where((ativo) => ativo).length;

  String _nomeDaMateria(int id) =>
      catalogo?.materias.where((m) => m.id == id).firstOrNull?.nome ??
      'Matéria selecionada';

  @override
  Widget build(BuildContext context) {
    final materiaId = filtro.materiaId;
    final status = filtro.status;
    void abrir() => _abrirFolha(context);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _BotaoFiltros(ativos: _ativos, aoTocar: abrir),
        if (!filtro.temFiltrosAtivos) ...[
          _ChipAtalho(rotulo: filtro.periodo.rotulo, aoTocar: abrir),
          _ChipAtalho(rotulo: 'Matéria', aoTocar: abrir),
        ] else ...[
          if (filtro.periodo != FiltroHistorico.periodoPadrao)
            _ChipRemovivel(
              rotulo: rotuloDoPeriodo(filtro, hoje),
              aoRemover: () =>
                  aoMudar(filtro.comPeriodo(FiltroHistorico.periodoPadrao)),
            ),
          if (materiaId != null)
            _ChipRemovivel(
              rotulo: _nomeDaMateria(materiaId),
              aoRemover: () => aoMudar(filtro.copiarCom(semMateria: true)),
            ),
          if (status != null)
            _ChipRemovivel(
              rotulo: rotulosStatusHistorico[status] ?? status.name,
              aoRemover: () => aoMudar(filtro.copiarCom(semStatus: true)),
            ),
        ],
      ],
    );
  }
}

/// Botão escuro "Filtros" com a quantidade de filtros ativos.
class _BotaoFiltros extends StatelessWidget {
  const _BotaoFiltros({required this.ativos, required this.aoTocar});

  final int ativos;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final raio = BorderRadius.circular(AppRaios.campo);
    return Semantics(
      button: true,
      label: ativos == 0 ? 'Filtros' : 'Filtros, $ativos ativos',
      excludeSemantics: true,
      child: Material(
        color: c.tinta,
        borderRadius: raio,
        child: InkWell(
          borderRadius: raio,
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcones.filtros, size: 18, color: c.fundo),
                const SizedBox(width: 8),
                Text(
                  'Filtros',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: c.fundo,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (ativos > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.fundo,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$ativos',
                      style: TextStyle(
                        fontFamily: AppFontes.titulos,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: c.tinta,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Atalho neutro com seta (abre a folha).
class _ChipAtalho extends StatelessWidget {
  const _ChipAtalho({required this.rotulo, required this.aoTocar});

  final String rotulo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final raio = BorderRadius.circular(AppRaios.campo);
    return Material(
      color: c.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: raio,
        side: BorderSide(color: c.bordaCampo, width: 1.5),
      ),
      child: InkWell(
        borderRadius: raio,
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                rotulo,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(width: 6),
              Icon(AppIcones.expandir, size: 16, color: c.texto2),
            ],
          ),
        ),
      ),
    );
  }
}

/// Filtro ativo: texto + ✕ para removê-lo.
class _ChipRemovivel extends StatelessWidget {
  const _ChipRemovivel({required this.rotulo, required this.aoRemover});

  final String rotulo;
  final VoidCallback aoRemover;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final raio = BorderRadius.circular(AppRaios.campo);
    return Semantics(
      button: true,
      label: 'Remover filtro $rotulo',
      excludeSemantics: true,
      child: Material(
        color: c.primariaSuave,
        shape: RoundedRectangleBorder(
          borderRadius: raio,
          side: BorderSide(color: c.primaria, width: 1.5),
        ),
        child: InkWell(
          borderRadius: raio,
          onTap: aoRemover,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  rotulo,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: c.primariaTextoSuave,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(AppIcones.fechar, size: 16, color: c.primariaTextoSuave),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
