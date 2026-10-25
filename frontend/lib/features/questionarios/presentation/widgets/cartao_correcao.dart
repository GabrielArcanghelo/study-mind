import 'package:flutter/material.dart';

import '../../data/models/questionario.dart';
import '../../data/models/resultado_questionario.dart';

/// Uma questão já corrigida: a alternativa certa em verde, a escolha errada
/// do aluno em vermelho e a explicação da IA.
class CartaoCorrecao extends StatelessWidget {
  const CartaoCorrecao({
    super.key,
    required this.numero,
    required this.questao,
    required this.escolhida,
    required this.detalhe,
  });

  final int numero;
  final Questao questao;
  final String? escolhida;

  /// `null` só se o back-end não corrigiu a questão (não deve acontecer:
  /// o app envia todas).
  final DetalheCorrecao? detalhe;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = _CoresCorrecao.de(tema);
    final detalhe = this.detalhe;
    final acertou = detalhe?.correta ?? false;

    final situacao = escolhida == null
        ? 'Em branco'
        : (acertou ? 'Você acertou' : 'Você errou');

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  acertou ? Icons.check_circle : Icons.cancel,
                  color: acertou ? cores.certo : cores.errado,
                ),
                const SizedBox(width: 8),
                Text(
                  'Questão $numero · $situacao',
                  style: tema.textTheme.labelLarge,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(questao.enunciado, style: tema.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final alternativa in questao.alternativas)
              _Alternativa(
                texto: alternativa,
                correta: alternativa == detalhe?.alternativaCorreta,
                escolhida: alternativa == escolhida,
                cores: cores,
              ),
            if (detalhe?.explicacao case final explicacao?) ...[
              const SizedBox(height: 8),
              Text('Explicação', style: tema.textTheme.labelLarge),
              const SizedBox(height: 4),
              Text(explicacao),
            ],
          ],
        ),
      ),
    );
  }
}

class _Alternativa extends StatelessWidget {
  const _Alternativa({
    required this.texto,
    required this.correta,
    required this.escolhida,
    required this.cores,
  });

  final String texto;
  final bool correta;
  final bool escolhida;
  final _CoresCorrecao cores;

  @override
  Widget build(BuildContext context) {
    final (icone, cor, rotulo) = switch ((correta, escolhida)) {
      (true, true) => (
        Icons.check_circle,
        cores.certo,
        'Sua resposta · correta',
      ),
      (true, false) => (
        Icons.check_circle_outline,
        cores.certo,
        'Resposta correta',
      ),
      (false, true) => (Icons.cancel, cores.errado, 'Sua resposta'),
      (false, false) => (Icons.radio_button_unchecked, null, null),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 20, color: cor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  texto,
                  style: TextStyle(
                    color: cor,
                    fontWeight: cor == null ? null : FontWeight.w600,
                  ),
                ),
                if (rotulo != null)
                  Text(
                    rotulo,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: cor),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Verde e vermelho com contraste adequado nos temas claro e escuro.
class _CoresCorrecao {
  const _CoresCorrecao({required this.certo, required this.errado});

  factory _CoresCorrecao.de(ThemeData tema) {
    final escuro = tema.brightness == Brightness.dark;
    return _CoresCorrecao(
      certo: escuro ? Colors.green.shade300 : Colors.green.shade800,
      errado: tema.colorScheme.error,
    );
  }

  final Color certo;
  final Color errado;
}
