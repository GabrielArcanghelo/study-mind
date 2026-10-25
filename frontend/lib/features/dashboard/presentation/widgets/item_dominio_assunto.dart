import 'package:flutter/material.dart';

import '../../../../core/utils/datas.dart';
import '../../data/models/dominio.dart';
import 'barra_percentual.dart';

/// Depois de quantos dias sem estudar o app avisa que o domínio está caindo.
/// (O back-end reduz o coeficiente linearmente até zerar em 30 dias.)
const diasParaAvisoDeQueda = 7;

/// Assunto no detalhamento de uma matéria.
class ItemDominioAssunto extends StatelessWidget {
  const ItemDominioAssunto({
    super.key,
    required this.assunto,
    required this.cor,
    required this.agora,
  });

  final DominioAssunto assunto;
  final Color cor;

  /// Instante atual, calculado uma vez pela lista inteira.
  final DateTime agora;

  bool get _dominioCaindo {
    final ultimaVez = assunto.ultimaVezEstudado;
    return ultimaVez != null &&
        agora.difference(ultimaVez).inDays >= diasParaAvisoDeQueda;
  }

  String? get _resumo {
    final partes = [
      if (assunto.totalInteracoes case final total? when total > 0)
        '${assunto.interacoesCorretas ?? 0} de $total acertos',
      if (assunto.ultimaVezEstudado case final ultimaVez?)
        'Estudado em ${Datas.formatarDataHora(ultimaVez)}',
    ];
    return partes.isEmpty ? null : partes.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final resumo = _resumo;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(assunto.nome, style: tema.textTheme.titleMedium),
            const SizedBox(height: 8),
            BarraPercentual(
              valor: assunto.coeficiente,
              cor: cor,
              semValor: 'Ainda não estudado',
            ),
            if (resumo != null) ...[
              const SizedBox(height: 4),
              Text(resumo, style: tema.textTheme.bodySmall),
            ],
            if (_dominioCaindo) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.trending_down,
                    size: 18,
                    color: tema.colorScheme.error,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Domínio caindo: revise para recuperar.',
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: tema.colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
