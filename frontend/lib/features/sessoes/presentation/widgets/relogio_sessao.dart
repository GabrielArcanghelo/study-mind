import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/anel_progresso.dart';
import '../../data/models/sessao.dart';
import '../../data/regras_sessao.dart';

/// Timer circular (anel de 272 px) de uma sessão em andamento.
///
/// Não guarda estado: recebe [agora] (de um `ComRelogio`) e calcula o tempo
/// a partir de `iniciada_em`, que veio da API. Na sessão agendada é uma
/// contagem regressiva; na imediata ("Estudar agora") é progressiva e para
/// no teto.
class RelogioSessao extends StatelessWidget {
  const RelogioSessao({super.key, required this.sessao, required this.agora});

  static const _tamanho = 272.0;

  final Sessao sessao;
  final DateTime agora;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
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

    // Azul no normal; laranja perto do limite ou no limite da imediata.
    final cor = sessao.imediata && (esgotado || pertoDoTeto(sessao, agora))
        ? c.chama
        : c.primaria;
    final longo = tempo.length > 5;

    return Semantics(
      label: descricao,
      excludeSemantics: true,
      child: AnelProgresso(
        valor: progresso,
        cor: cor,
        trilho: c.trilho,
        tamanho: _tamanho,
        espessura: 14,
        centro: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (sessao.imediata && esgotado) ...[
              Icon(AppIcones.timerEsgotado, color: c.chama, size: 30),
              const SizedBox(height: 6),
            ],
            Text(
              tempo,
              style: tema.textTheme.displayLarge?.copyWith(
                fontSize: longo ? 48 : 60,
                color: c.tinta,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              legenda,
              style: tema.textTheme.bodyMedium?.copyWith(color: c.textoSuave),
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
