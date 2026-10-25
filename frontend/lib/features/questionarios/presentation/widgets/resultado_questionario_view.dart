import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/utils/formatadores.dart';
import '../../../../shared/widgets/anel_progresso.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../data/models/questionario.dart';
import '../../data/models/resultado_questionario.dart';
import 'cartao_correcao.dart';

/// Resultado logo após responder: anel com a pontuação e a correção de
/// cada questão. Não fica salvo no app (sem histórico no MVP).
class ResultadoQuestionarioView extends StatelessWidget {
  const ResultadoQuestionarioView({
    super.key,
    required this.questionario,
    required this.resultado,
    required this.escolhas,
    required this.aoRefazer,
    required this.aoVoltar,
  });

  final Questionario questionario;
  final ResultadoQuestionario resultado;
  final Map<int, String> escolhas;
  final VoidCallback aoRefazer;
  final VoidCallback aoVoltar;

  @override
  Widget build(BuildContext context) {
    final questoes = questionario.questoes;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  _Placar(resultado: resultado),
                  const SizedBox(height: 24),
                  Text(
                    'Correção',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  for (final (indice, questao) in questoes.indexed) ...[
                    CartaoCorrecao(
                      numero: indice + 1,
                      questao: questao,
                      escolhida: escolhas[questao.id],
                      detalhe: resultado.detalheDa(questao.id),
                    ),
                    const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: aoRefazer,
                      icon: const Icon(AppIcones.revisar, size: 20),
                      label: const Text('Refazer'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: BotaoPrincipal(
                      texto: 'Voltar',
                      aoPressionar: aoVoltar,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Placar extends StatelessWidget {
  const _Placar({required this.resultado});

  final ResultadoQuestionario resultado;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final percentual = Formatadores.percentual(resultado.pontuacao);
    final acertos = resultado.acertos == 1
        ? '1 acerto'
        : '${resultado.acertos} acertos';

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: c.borda),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            AnelProgresso(
              valor: resultado.pontuacao / 100,
              cor: c.sucesso,
              trilho: c.sucessoSuave,
              tamanho: 164,
              espessura: 14,
              centro: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$percentual%',
                    style: tema.textTheme.displaySmall?.copyWith(fontSize: 30),
                  ),
                  Text(
                    '${resultado.acertos} de ${resultado.totalQuestoes}',
                    style: tema.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '$acertos de ${resultado.totalQuestoes}',
              style: tema.textTheme.headlineSmall,
            ),
          ],
        ),
      ),
    );
  }
}
