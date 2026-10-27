import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/utils/datas.dart';
import '../../../../shared/widgets/etiqueta_dificuldade.dart';
import '../../data/models/flashcard.dart';

/// Flashcard na lista do assunto: mostra a pergunta e a situação da revisão
/// (atrasada em coral, hoje em azul, futura em cinza); ao expandir, a
/// resposta.
class ItemFlashcard extends StatelessWidget {
  const ItemFlashcard({super.key, required this.flashcard, required this.hoje});

  final Flashcard flashcard;

  /// Dia do aluno, calculado uma vez pela lista inteira.
  final DataCalendario hoje;

  String get _situacao {
    final data = flashcard.proximaRevisao;
    if (data == hoje) return 'Revisar hoje';
    if (flashcard.pendenteEm(hoje)) {
      return 'Revisão atrasada (desde ${data.formatar()})';
    }
    return 'Próxima revisão: ${data.formatar()}';
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final hojeMesmo = flashcard.proximaRevisao == hoje;
    final atrasada = flashcard.pendenteEm(hoje) && !hojeMesmo;
    final (icone, cor) = atrasada
        ? (AppIcones.relogio, c.erroTexto)
        : hojeMesmo
        ? (AppIcones.notificacoes, c.primaria)
        : (AppIcones.data, c.textoSuave);

    return Card(
      child: ExpansionTile(
        // Sem as linhas que o ExpansionTile desenha ao abrir.
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.fromLTRB(18, 8, 14, 8),
        iconColor: c.textoSuave,
        collapsedIconColor: c.textoSuave,
        title: Text(flashcard.pergunta, style: tema.textTheme.titleMedium),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Icon(icone, size: 16, color: cor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _situacao,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: cor,
                    fontWeight: atrasada || hojeMesmo ? FontWeight.w600 : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              EtiquetaDificuldade(dificuldade: flashcard.dificuldade),
            ],
          ),
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        children: [
          Text('RESPOSTA', style: tema.textTheme.labelSmall),
          const SizedBox(height: 4),
          SelectableText(flashcard.resposta, style: tema.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
