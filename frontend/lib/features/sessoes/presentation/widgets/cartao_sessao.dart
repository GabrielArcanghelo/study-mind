import 'package:flutter/material.dart';

import '../../../../core/utils/datas.dart';
import '../../data/models/sessao.dart';
import '../../data/regras_sessao.dart';
import '../../providers/sessoes_provider.dart';
import 'etiqueta_situacao.dart';
import 'marcador_materia.dart';

/// Sessão na lista da agenda: horário (UTC-3), título, matéria e situação.
class CartaoSessao extends StatelessWidget {
  const CartaoSessao({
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

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 56,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Datas.formatarHora(sessao.inicioPrevisto),
                      style: tema.textTheme.titleSmall,
                    ),
                    Text(_fimExibido(sessao), style: tema.textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sessao.titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    MarcadorMateria(assunto: assunto),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              EtiquetaSituacao(situacao: situacaoDe(sessao, agora)),
            ],
          ),
        ),
      ),
    );
  }

  /// Na imediata, o fim previsto é só o teto: mostra o fim real, se houver.
  static String _fimExibido(Sessao sessao) {
    if (!sessao.imediata) return Datas.formatarHora(sessao.fimPrevisto);
    final fim = sessao.concluidaEm;
    if (fim != null) return Datas.formatarHora(fim);
    // Descartada (cancelada) não tem horário de término.
    return sessao.status == StatusSessao.emAndamento ? 'Agora' : '—';
  }
}
