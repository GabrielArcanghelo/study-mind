import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../data/models/sessao.dart';
import '../../data/regras_sessao.dart';
import '../../providers/sessoes_provider.dart';
import 'com_relogio.dart';
import 'marcador_materia.dart';

/// Destaque da sessão em andamento (topo da agenda e Início), com o tempo ao
/// vivo: restante na agendada, estudado na imediata. Tocar abre o timer.
///
/// Fica azul (cartão de destaque). Imediata que já passou do teto fica
/// laranja e avisa há quanto tempo está aberta, para quem esqueceu o
/// cronômetro ligado concluir ou descartar.
class CartaoEmAndamento extends StatelessWidget {
  const CartaoEmAndamento({
    super.key,
    required this.sessao,
    required this.assunto,
    required this.aoTocar,
  });

  final Sessao sessao;
  final AssuntoDoCatalogo? assunto;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;

    return ComRelogio(
      builder: (context, agora) {
        final esquecida = tetoAtingido(sessao, agora);
        final (fundo, texto) = esquecida
            ? (c.chamaSuave, c.atencaoTexto)
            : (c.primaria, c.noPrimaria);
        final raio = BorderRadius.circular(AppRaios.destaque);

        return Material(
          color: fundo,
          borderRadius: raio,
          child: InkWell(
            borderRadius: raio,
            onTap: aoTocar,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: texto.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRaios.icone + 1),
                    ),
                    child: Icon(
                      esquecida ? AppIcones.timerEsgotado : AppIcones.timer,
                      size: 22,
                      color: texto,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Em andamento',
                          style: tema.textTheme.labelMedium?.copyWith(
                            color: texto,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          sessao.titulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tema.textTheme.titleMedium?.copyWith(
                            color: texto,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        MarcadorMateria(
                          assunto: assunto,
                          corTexto: texto.withValues(alpha: 0.9),
                        ),
                        if (esquecida) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Sessão aberta há '
                            '${formatarTempoAberta(tempoAberta(sessao, agora))}'
                            '. Conclua ou descarte.',
                            style: tema.textTheme.bodyMedium?.copyWith(
                              color: texto,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _tempo(agora),
                    style: TextStyle(
                      fontFamily: AppFontes.titulos,
                      fontWeight: FontWeight.w700,
                      fontSize: 22,
                      color: texto,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _tempo(DateTime agora) {
    if (sessao.imediata) {
      return formatarCronometro(tempoDecorrido(sessao, agora));
    }
    final restante = tempoRestante(sessao, agora);
    return restante == Duration.zero ? 'Fim!' : formatarCronometro(restante);
  }
}
