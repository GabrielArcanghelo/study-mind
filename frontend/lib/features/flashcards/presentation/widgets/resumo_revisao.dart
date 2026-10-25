import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/botao_principal.dart';

/// Fim da sessão de revisão: selo verde, resumo e os contadores
/// "Lembrou" / "Voltam amanhã".
class ResumoRevisao extends StatelessWidget {
  const ResumoRevisao({
    super.key,
    required this.revisados,
    required this.lembrados,
    required this.aoVoltar,
  });

  final int revisados;
  final int lembrados;
  final VoidCallback aoVoltar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final cards = revisados == 1 ? '1 card' : '$revisados cards';
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: c.sucessoSuave,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          color: c.sucesso,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          AppIcones.confirmar,
                          size: 40,
                          color: c.superficie,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Revisão concluída!',
                      textAlign: TextAlign.center,
                      style: tema.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Você revisou $cards e lembrou de $lembrados. '
                      'Os que você não lembrou voltam amanhã.',
                      textAlign: TextAlign.center,
                      style: tema.textTheme.bodyLarge?.copyWith(
                        color: c.texto2,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: _Contador(
                            numero: lembrados,
                            rotulo: 'Lembrou',
                            cor: c.sucessoForte,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _Contador(
                            numero: revisados - lembrados,
                            rotulo: 'Voltam amanhã',
                            cor: c.erroTexto,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          BotaoPrincipal(texto: 'Voltar', aoPressionar: aoVoltar),
        ],
      ),
    );
  }
}

class _Contador extends StatelessWidget {
  const _Contador({
    required this.numero,
    required this.rotulo,
    required this.cor,
  });

  final int numero;
  final String rotulo;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        child: Column(
          children: [
            Text(
              '$numero',
              style: TextStyle(
                fontFamily: AppFontes.titulos,
                fontWeight: FontWeight.w800,
                fontSize: 30,
                color: cor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              rotulo,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
