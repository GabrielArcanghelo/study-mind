import 'package:flutter/material.dart';

import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/paleta_materias.dart';
import '../../../../core/utils/datas.dart';
import '../../data/models/sessao.dart';
import '../../data/regras_sessao.dart';
import '../../providers/sessoes_provider.dart';
import 'etiqueta_situacao.dart';

/// Sessão passada no histórico: barra lateral de 4 px na cor da matéria,
/// título, "Matéria · início–fim" e a etiqueta da situação.
class CartaoHistorico extends StatelessWidget {
  const CartaoHistorico({
    super.key,
    required this.sessao,
    required this.assunto,
    required this.agora,
    required this.aoTocar,
  });

  final Sessao sessao;
  final AssuntoDoCatalogo? assunto;
  final DateTime agora;
  final VoidCallback aoTocar;

  String get _horario {
    final inicio = Datas.formatarHora(
      sessao.iniciadaEm ?? sessao.inicioPrevisto,
    );
    final fim =
        sessao.concluidaEm ?? (sessao.imediata ? null : sessao.fimPrevisto);
    return fim == null ? inicio : '$inicio–${Datas.formatarHora(fim)}';
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final assunto = this.assunto;
    final corMateria = assunto == null
        ? c.bordaCampo
        : context.coresMateria(assunto.materiaCor).cor;
    final detalhe = [
      if (assunto != null) assunto.materiaNome,
      _horario,
    ].join(' · ');
    final raio = BorderRadius.circular(AppRaios.cartao);

    return Material(
      color: c.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: raio,
        side: BorderSide(color: c.borda),
      ),
      child: InkWell(
        borderRadius: raio,
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 4,
                  decoration: BoxDecoration(
                    color: corMateria,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        sessao.titulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(detalhe, style: tema.textTheme.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Center(
                  child: EtiquetaSituacao(situacao: situacaoDe(sessao, agora)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
