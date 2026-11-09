import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../data/models/sequencia.dart';

/// Texto de situação da sequência. Função pura, para poder ser testada.
String mensagemDaSequencia(Sequencia sequencia) {
  final usaMeta = sequencia.regra == RegraSequencia.metaDiaria;
  if (sequencia.estudouHoje) {
    return usaMeta
        ? 'Você bateu sua meta de hoje. Continue assim!'
        : 'Você já estudou hoje. Continue assim!';
  }
  if (sequencia.emRisco) {
    final dias = sequencia.atual == 1 ? '1 dia' : '${sequencia.atual} dias';
    return usaMeta
        ? 'Bata sua meta de hoje para não perder sua sequência de $dias.'
        : 'Estude hoje para não perder sua sequência de $dias.';
  }
  return usaMeta
      ? 'Bata sua meta diária para começar uma sequência.'
      : 'Revise um flashcard ou responda um questionário para começar '
            'uma sequência.';
}

/// Destaque da aba Início: dias seguidos de estudo, em laranja "chama"
/// (energia e urgência leve, nunca o vermelho de erro).
class CartaoSequencia extends StatelessWidget {
  const CartaoSequencia({super.key, required this.sequencia});

  final Sequencia sequencia;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final ativa = sequencia.atual > 0;
    final recorde = sequencia.maior == 1 ? '1 dia' : '${sequencia.maior} dias';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.chamaSuave,
        borderRadius: BorderRadius.circular(AppRaios.destaque),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                AppIcones.sequencia,
                size: 30,
                // Apagado quando não há sequência ativa.
                color: ativa ? c.chama : c.textoSuave,
              ),
              const SizedBox(width: 10),
              Text(
                '${sequencia.atual}',
                style: TextStyle(
                  fontFamily: AppFontes.titulos,
                  fontWeight: FontWeight.w800,
                  fontSize: 34,
                  height: 1,
                  color: c.tinta,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  sequencia.atual == 1 ? 'dia seguido' : 'dias seguidos',
                  style: tema.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Recorde: $recorde',
            style: tema.textTheme.bodyMedium?.copyWith(color: c.chamaTexto),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (sequencia.emRisco) ...[
                Icon(AppIcones.alerta, size: 18, color: c.chamaTexto),
                const SizedBox(width: 8),
              ] else if (sequencia.estudouHoje) ...[
                Icon(AppIcones.sucesso, size: 18, color: c.sucessoTexto),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  mensagemDaSequencia(sequencia),
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: sequencia.emRisco ? c.chamaTexto : c.texto2,
                    fontWeight: sequencia.emRisco ? FontWeight.w600 : null,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
