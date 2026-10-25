import 'package:flutter/material.dart';

import '../../core/theme/app_icones.dart';
import '../../core/theme/cores_study_mind.dart';
import 'icone_em_quadrado.dart';

/// Estado de erro de uma tela inteira, com botão "Tentar novamente".
class MensagemErro extends StatelessWidget {
  const MensagemErro({
    super.key,
    required this.mensagem,
    this.aoTentarNovamente,
  });

  final String mensagem;
  final VoidCallback? aoTentarNovamente;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const IconeEmQuadrado(
                icone: AppIcones.erro,
                tom: TomFuncao.erro,
                tamanho: 64,
              ),
              const SizedBox(height: 16),
              Text(
                mensagem,
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: context.coresSM.texto2,
                ),
              ),
              if (aoTentarNovamente != null) ...[
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: aoTentarNovamente,
                  icon: const Icon(AppIcones.atualizar, size: 18),
                  label: const Text('Tentar novamente'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
