import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/nivel_dominio.dart';
import '../../../../core/utils/datas.dart';
import '../../../../shared/widgets/etiqueta_status.dart';
import '../../../../shared/widgets/icone_em_quadrado.dart';
import '../../data/models/notificacao.dart';

/// Ícone e família de cor de cada tipo: lembrete = azul, atrasada =
/// laranja, perdida = coral, sequência = chama, metas = verde (alvo, como
/// no diálogo de metas).
({IconData icone, TomFuncao tom}) visualDaNotificacao(TipoNotificacao tipo) =>
    switch (tipo) {
      TipoNotificacao.lembrete => (
        icone: AppIcones.alarme,
        tom: TomFuncao.primaria,
      ),
      TipoNotificacao.atrasada => (
        icone: AppIcones.relogio,
        tom: TomFuncao.chama,
      ),
      TipoNotificacao.perdida => (
        icone: AppIcones.sessaoPerdida,
        tom: TomFuncao.erro,
      ),
      TipoNotificacao.sequenciaEmRisco => (
        icone: AppIcones.sequencia,
        tom: TomFuncao.chama,
      ),
      TipoNotificacao.metaDiaria || TipoNotificacao.metaSemanal => (
        icone: AppIcones.metas,
        tom: TomFuncao.sucesso,
      ),
      TipoNotificacao.teste || TipoNotificacao.desconhecido => (
        icone: AppIcones.notificacoes,
        tom: TomFuncao.neutro,
      ),
    };

/// Uma notificação na lista. As novas (não lidas antes desta visita) ficam
/// em destaque: borda azul, título em negrito e a etiqueta "Nova".
class CartaoNotificacao extends StatelessWidget {
  const CartaoNotificacao({
    super.key,
    required this.notificacao,
    this.nova = false,
    this.aoTocar,
  });

  final Notificacao notificacao;
  final bool nova;

  /// `null` quando a notificação não leva a lugar nenhum (sem sessão).
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final visual = visualDaNotificacao(notificacao.tipo);
    final momento = notificacao.momento;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRaios.destaque),
        side: BorderSide(
          color: nova ? c.primaria.withValues(alpha: 0.35) : c.borda,
          width: nova ? 1.5 : 1,
        ),
      ),
      child: ListTile(
        onTap: aoTocar,
        isThreeLine: true,
        contentPadding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
        leading: IconeEmQuadrado(
          icone: visual.icone,
          tom: visual.tom,
          tamanho: 44,
        ),
        title: Text(
          notificacao.titulo,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: tema.textTheme.titleMedium?.copyWith(
            fontWeight: nova ? FontWeight.bold : FontWeight.w600,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              notificacao.corpo,
              style: tema.textTheme.bodyMedium?.copyWith(color: c.texto2),
            ),
            if (momento != null) ...[
              const SizedBox(height: 4),
              Text(
                Datas.formatarDataHora(momento),
                style: tema.textTheme.bodySmall,
              ),
            ],
          ],
        ),
        trailing: nova
            ? EtiquetaStatus(
                texto: 'Nova',
                cores: CoresEtiqueta(fundo: c.primaria, texto: c.noPrimaria),
              )
            : (aoTocar != null
                  ? Icon(AppIcones.avancar, size: 20, color: c.textoSuave)
                  : null),
      ),
    );
  }
}
