import 'package:flutter/material.dart';

import '../../data/models/sessao.dart';
import '../../data/regras_sessao.dart';

/// Timer circular de uma sessão em andamento.
///
/// Não guarda estado: recebe [agora] (de um `ComRelogio`) e calcula o tempo
/// a partir de `iniciada_em`, que veio da API. Na sessão agendada é uma
/// contagem regressiva; na imediata ("Estudar agora") é progressiva e para
/// no teto.
class RelogioSessao extends StatelessWidget {
  const RelogioSessao({super.key, required this.sessao, required this.agora});

  static const _tamanho = 220.0;

  final Sessao sessao;
  final DateTime agora;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    final restante = tempoRestante(sessao, agora);
    final total = sessao.duracao.inSeconds;
    final progresso = total == 0 ? 1.0 : 1 - restante.inSeconds / total;
    final esgotado = restante == Duration.zero;

    final (tempo, legenda, descricao) = sessao.imediata
        ? _progressivo(esgotado)
        : (
            formatarCronometro(restante),
            esgotado ? 'Tempo concluído!' : 'restantes',
            esgotado
                ? 'Tempo concluído'
                : 'Faltam ${formatarCronometro(restante)}',
          );

    final cor = !sessao.imediata
        ? null
        : esgotado
        ? cores.error
        : pertoDoTeto(sessao, agora)
        ? cores.tertiary
        : null;

    return Semantics(
      label: descricao,
      child: SizedBox.square(
        dimension: _tamanho,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: progresso,
              strokeWidth: 10,
              color: cor,
              backgroundColor: cores.surfaceContainerHighest,
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tempo,
                    style: tema.textTheme.displayMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(legenda, style: tema.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// O anel enche até o teto; o número é o tempo já estudado.
  (String, String, String) _progressivo(bool noTeto) {
    final decorrido = formatarCronometro(tempoDecorrido(sessao, agora));
    final teto = formatarDuracao(sessao.duracao);
    return noTeto
        ? (decorrido, 'limite de $teto', 'Limite de $teto atingido')
        : (decorrido, 'estudados', '$decorrido estudados');
  }
}
