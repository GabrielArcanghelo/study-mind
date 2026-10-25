import 'package:flutter/material.dart';

import '../../core/theme/cores_study_mind.dart';
import 'icone_em_quadrado.dart';

/// Mensagem amigável para listas sem itens (ou telas ainda sem conteúdo):
/// ícone grande num quadrado suave, título, texto e botão, centralizados.
class EstadoVazio extends StatelessWidget {
  const EstadoVazio({
    super.key,
    required this.icone,
    required this.titulo,
    this.mensagem,
    this.acao,
    this.tom = TomFuncao.primaria,
  });

  final IconData icone;
  final String titulo;
  final String? mensagem;

  /// Botão opcional, ex.: "Criar matéria".
  final Widget? acao;

  /// Cor da função do ícone (ex.: violeta quando a ação é gerar com IA).
  final TomFuncao tom;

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
              IconeEmQuadrado.grande(icone: icone, tom: tom),
              const SizedBox(height: 22),
              Text(
                titulo,
                style: tema.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              if (mensagem != null) ...[
                const SizedBox(height: 8),
                Text(
                  mensagem!,
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: context.coresSM.textoSuave,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              if (acao != null) ...[const SizedBox(height: 24), acao!],
            ],
          ),
        ),
      ),
    );
  }
}
