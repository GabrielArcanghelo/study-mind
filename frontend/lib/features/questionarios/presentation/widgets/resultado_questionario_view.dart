import 'package:flutter/material.dart';

import '../../../../core/utils/formatadores.dart';
import '../../data/models/questionario.dart';
import '../../data/models/resultado_questionario.dart';
import 'cartao_correcao.dart';

/// Resultado logo após responder: pontuação em destaque e a correção de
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
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Placar(resultado: resultado),
            const SizedBox(height: 16),
            for (final (indice, questao) in questoes.indexed) ...[
              CartaoCorrecao(
                numero: indice + 1,
                questao: questao,
                escolhida: escolhas[questao.id],
                detalhe: resultado.detalheDa(questao.id),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(140, 48),
                  ),
                  onPressed: aoRefazer,
                  icon: const Icon(Icons.replay),
                  label: const Text('Refazer'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(140, 48),
                  ),
                  onPressed: aoVoltar,
                  child: const Text('Voltar'),
                ),
              ],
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
    final cores = tema.colorScheme;
    final percentual = Formatadores.percentual(resultado.pontuacao);
    final acertos = resultado.acertos == 1
        ? '1 acerto'
        : '${resultado.acertos} acertos';

    return Card(
      margin: EdgeInsets.zero,
      color: cores.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              '$percentual%',
              style: tema.textTheme.displayMedium?.copyWith(
                color: cores.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$acertos de ${resultado.totalQuestoes}',
              style: tema.textTheme.titleMedium?.copyWith(
                color: cores.onPrimaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
