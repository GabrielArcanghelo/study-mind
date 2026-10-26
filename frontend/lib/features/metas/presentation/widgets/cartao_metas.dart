import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/utils/formatadores.dart';
import '../../../../shared/widgets/icone_em_quadrado.dart';
import '../../../dashboard/presentation/widgets/barra_percentual.dart';
import '../../data/models/metas.dart';
import 'dialogo_metas.dart';

/// Situação de uma meta já definida. Função pura, para poder ser testada.
/// [periodo] completa a frase: "de hoje" ou "da semana".
String mensagemDaMeta(ProgressoMeta meta, {required String periodo}) {
  if (meta.cumprida) return 'Meta $periodo cumprida! Parabéns! 🎉';
  return 'Faltam ${Formatadores.minutos(meta.faltam)} para a meta $periodo.';
}

/// Rótulo da linha semanal com o período. Ex.: "Esta semana (12/10 a 18/10)".
String rotuloDaSemana(ProgressoMetas metas) =>
    'Esta semana (${metas.inicioSemana.formatarDiaMes()} a '
    '${metas.fimSemana.formatarDiaMes()})';

/// Cartão do Início com o percentual das metas de hoje e da semana (US08).
/// Sem nenhuma meta, vira um convite para criar.
class CartaoMetas extends StatelessWidget {
  const CartaoMetas({super.key, required this.metas});

  final ProgressoMetas metas;

  @override
  Widget build(BuildContext context) {
    void editar() => abrirDialogoMetas(context, metas);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRaios.destaque),
        side: BorderSide(color: context.coresSM.borda),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: metas.temAlguma
            ? _Progresso(metas: metas, aoEditar: editar)
            : _Convite(aoDefinir: editar),
      ),
    );
  }
}

class _Convite extends StatelessWidget {
  const _Convite({required this.aoDefinir});

  final VoidCallback aoDefinir;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const IconeEmQuadrado(
              icone: AppIcones.metas,
              tom: TomFuncao.sucesso,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Defina suas metas',
                style: tema.textTheme.titleLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Escolha quantos minutos quer estudar por dia e por semana e '
          'acompanhe aqui o seu progresso.',
          style: tema.textTheme.bodyMedium?.copyWith(
            color: context.coresSM.texto2,
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: aoDefinir,
          icon: const Icon(AppIcones.metas, size: 20),
          label: const Text('Definir metas'),
        ),
      ],
    );
  }
}

class _Progresso extends StatelessWidget {
  const _Progresso({required this.metas, required this.aoEditar});

  final ProgressoMetas metas;
  final VoidCallback aoEditar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              AppIcones.metas,
              color: context.coresSM.sucessoTexto,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Metas de estudo', style: tema.textTheme.titleLarge),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: aoEditar,
              icon: const Icon(AppIcones.editar, size: 18),
              label: const Text('Editar'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _LinhaMeta(
          rotulo: 'Hoje',
          periodo: 'de hoje',
          semMeta: 'Sem meta diária',
          meta: metas.diaria,
        ),
        const SizedBox(height: 16),
        _LinhaMeta(
          rotulo: rotuloDaSemana(metas),
          periodo: 'da semana',
          semMeta: 'Sem meta semanal',
          meta: metas.semanal,
        ),
      ],
    );
  }
}

class _LinhaMeta extends StatelessWidget {
  const _LinhaMeta({
    required this.rotulo,
    required this.periodo,
    required this.semMeta,
    required this.meta,
  });

  final String rotulo;
  final String periodo;
  final String semMeta;
  final ProgressoMeta meta;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final metaMinutos = meta.metaMinutos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(rotulo, style: tema.textTheme.titleSmall)),
            if (metaMinutos != null)
              Text(
                '${Formatadores.minutos(meta.minutosEstudados)} de '
                '${Formatadores.minutos(metaMinutos)}',
                style: tema.textTheme.bodySmall,
              ),
          ],
        ),
        const SizedBox(height: 6),
        BarraPercentual(
          valor: meta.percentual,
          cor: c.sucesso,
          trilho: c.sucessoSuave,
          altura: 10,
          semValor: semMeta,
        ),
        if (metaMinutos != null) ...[
          const SizedBox(height: 4),
          Text(
            mensagemDaMeta(meta, periodo: periodo),
            style: tema.textTheme.bodySmall?.copyWith(
              color: c.sucessoTexto,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
