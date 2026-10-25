import 'package:flutter/material.dart';

import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/utils/datas.dart';
import '../../data/models/sessao.dart';
import '../../data/regras_sessao.dart';
import '../../providers/sessoes_provider.dart';
import 'etiqueta_situacao.dart';
import 'marcador_materia.dart';

/// Sessão na lista da agenda: horário (UTC-3) à esquerda, título, matéria
/// e a etiqueta da situação. Na "Hora de começar" o cartão inteiro fica
/// azul (é o destaque da tela).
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
    final c = context.coresSM;
    final situacao = situacaoDe(sessao, agora);
    final destaque = situacao == SituacaoSessao.horaDeComecar;
    final corTexto = destaque ? c.noPrimaria : c.tinta;
    final corSuave = destaque
        ? c.noPrimaria.withValues(alpha: 0.85)
        : c.textoSuave;
    final raio = BorderRadius.circular(
      destaque ? AppRaios.destaque : AppRaios.cartao,
    );

    return Material(
      color: destaque ? c.primaria : c.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: raio,
        side: destaque ? BorderSide.none : BorderSide(color: c.borda),
      ),
      child: InkWell(
        borderRadius: raio,
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
          child: Row(
            children: [
              SizedBox(
                width: 58,
                child: Column(
                  children: [
                    Text(
                      Datas.formatarHora(sessao.inicioPrevisto),
                      style: TextStyle(
                        fontFamily: AppFontes.titulos,
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: corTexto,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      _fimExibido(sessao),
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: corSuave,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sessao.titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.titleMedium?.copyWith(
                        color: corTexto,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    MarcadorMateria(
                      assunto: assunto,
                      corTexto: destaque ? corSuave : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              EtiquetaSituacao(situacao: situacao, sobreDestaque: destaque),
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
