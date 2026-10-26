import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/nivel_dominio.dart';
import '../../../../core/utils/datas.dart';
import '../../../../core/utils/formatadores.dart';
import '../../../../shared/widgets/barra_progresso.dart';
import '../../data/models/dominio.dart';

/// Depois de quantos dias sem estudar o app avisa que o domínio está caindo.
/// (O back-end reduz o coeficiente linearmente até zerar em 30 dias.)
const diasParaAvisoDeQueda = 7;

/// Assunto no detalhamento de uma matéria: nome, percentual, barra na cor
/// do nível, acertos/última vez e o aviso laranja de "Domínio caindo".
class ItemDominioAssunto extends StatelessWidget {
  const ItemDominioAssunto({
    super.key,
    required this.assunto,
    required this.agora,
  });

  final DominioAssunto assunto;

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
    final c = context.coresSM;
    final valor = assunto.coeficiente;
    final nivel = coresDoNivel(nivelDeDominio(valor), c);
    final resumo = _resumo;
    final estiloNumero = TextStyle(
      fontFamily: AppFontes.titulos,
      fontWeight: FontWeight.w700,
      fontSize: 15,
      color: c.tinta,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(assunto.nome, style: tema.textTheme.titleMedium),
                ),
                Text(
                  valor == null ? '—' : '${Formatadores.percentual(valor)}%',
                  style: estiloNumero,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (valor == null)
              Text('Ainda não estudado', style: tema.textTheme.bodySmall)
            else
              BarraProgresso(valor: valor / 100, cor: nivel.barra),
            if (resumo != null) ...[
              const SizedBox(height: 8),
              Text(resumo, style: tema.textTheme.bodySmall),
            ],
            if (_dominioCaindo) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: c.chamaSuave,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      AppIcones.dominioCaindo,
                      size: 18,
                      color: c.chamaTexto,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Domínio caindo: revise para recuperar.',
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: c.chamaTexto,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
