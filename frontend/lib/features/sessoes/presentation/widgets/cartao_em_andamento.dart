import 'package:flutter/material.dart';

import '../../data/models/sessao.dart';
import '../../data/regras_sessao.dart';
import '../../providers/sessoes_provider.dart';
import 'com_relogio.dart';
import 'marcador_materia.dart';

/// Destaque da sessão em andamento (topo da agenda e Início), com o tempo ao
/// vivo: restante na agendada, estudado na imediata. Tocar abre o timer.
///
/// Imediata que já passou do teto avisa há quanto tempo está aberta, para
/// quem esqueceu o cronômetro ligado concluir ou descartar.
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
    final cores = tema.colorScheme;

    return ComRelogio(
      builder: (context, agora) {
        final esquecida = tetoAtingido(sessao, agora);
        final (fundo, texto) = esquecida
            ? (cores.errorContainer, cores.onErrorContainer)
            : (cores.primaryContainer, cores.onPrimaryContainer);

        return Card(
          margin: EdgeInsets.zero,
          color: fundo,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: aoTocar,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    esquecida ? Icons.timer_off_outlined : Icons.timer_outlined,
                    size: 36,
                    color: texto,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Em andamento',
                          style: tema.textTheme.labelLarge?.copyWith(
                            color: texto,
                          ),
                        ),
                        Text(
                          sessao.titulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tema.textTheme.titleMedium?.copyWith(
                            color: texto,
                          ),
                        ),
                        const SizedBox(height: 4),
                        MarcadorMateria(assunto: assunto),
                        if (esquecida) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Sessão aberta há '
                            '${formatarTempoAberta(tempoAberta(sessao, agora))}'
                            '. Conclua ou descarte.',
                            style: tema.textTheme.bodyMedium?.copyWith(
                              color: texto,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _tempo(agora),
                    style: tema.textTheme.headlineSmall?.copyWith(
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
    if (sessao.imediata)
      return formatarCronometro(tempoDecorrido(sessao, agora));
    final restante = tempoRestante(sessao, agora);
    return restante == Duration.zero ? 'Fim!' : formatarCronometro(restante);
  }
}
