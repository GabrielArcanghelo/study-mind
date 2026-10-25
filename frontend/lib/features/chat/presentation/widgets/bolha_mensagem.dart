import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/utils/datas.dart';
import '../../data/models/mensagem_chat.dart';

/// Avatar violeta da IA (32 px) à esquerda das respostas.
class AvatarIa extends StatelessWidget {
  const AvatarIa({super.key, this.tamanho = 32});

  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        color: c.iaSuave,
        borderRadius: BorderRadius.circular(tamanho * 0.3),
      ),
      child: Icon(AppIcones.ia, size: tamanho * 0.5, color: c.iaTexto),
    );
  }
}

/// Bolha de uma mensagem. As respostas da IA são renderizadas como Markdown
/// (bolha branca com borda e avatar violeta); as do aluno, como texto
/// simples numa bolha azul.
class BolhaMensagem extends StatelessWidget {
  const BolhaMensagem({
    super.key,
    required this.mensagem,
    this.flashcardsCriados = 0,
    this.aoAbrirQuestionario,
    this.aoRevisarFlashcards,
  });

  final MensagemChat mensagem;

  /// Flashcards que a IA salvou nesta resposta (0 = nenhum / desconhecido).
  final int flashcardsCriados;

  /// Chamado com o id do questionário que a IA gerou e salvou.
  final ValueChanged<int>? aoAbrirQuestionario;
  final VoidCallback? aoRevisarFlashcards;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final doAssistente = mensagem.doAssistente;
    final idQuestionario = mensagem.idQuestionarioGerado;

    const grande = Radius.circular(20);
    const pequeno = Radius.circular(6);
    final raio = doAssistente
        ? const BorderRadius.only(
            topLeft: pequeno,
            topRight: grande,
            bottomLeft: grande,
            bottomRight: grande,
          )
        : const BorderRadius.only(
            topLeft: grande,
            topRight: grande,
            bottomLeft: grande,
            bottomRight: pequeno,
          );
    final corTexto = doAssistente ? c.texto2 : c.noPrimaria;
    final corHora = doAssistente
        ? c.textoSuave
        : c.noPrimaria.withValues(alpha: 0.8);

    final bolha = Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: doAssistente ? c.superficie : c.primaria,
        borderRadius: raio,
        border: doAssistente ? Border.all(color: c.borda) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (doAssistente)
            MarkdownBody(
              data: mensagem.conteudo,
              selectable: true,
              styleSheet: MarkdownStyleSheet.fromTheme(tema).copyWith(
                p: tema.textTheme.bodyLarge?.copyWith(
                  color: corTexto,
                  height: 1.55,
                ),
                strong: TextStyle(fontWeight: FontWeight.w700, color: c.tinta),
                blockSpacing: 10,
                code: tema.textTheme.bodyMedium?.copyWith(
                  backgroundColor: c.fundo,
                ),
                codeblockDecoration: BoxDecoration(
                  color: c.fundo,
                  borderRadius: BorderRadius.circular(14),
                ),
                blockquoteDecoration: BoxDecoration(
                  color: c.fundo,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            )
          else
            SelectableText(
              mensagem.conteudo,
              style: tema.textTheme.bodyLarge?.copyWith(
                color: corTexto,
                height: 1.45,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            Datas.formatarHora(mensagem.criadoEm),
            style: tema.textTheme.bodySmall?.copyWith(
              color: corHora,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );

    if (!doAssistente) {
      return Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: bolha,
        ),
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 5, right: 10),
              child: AvatarIa(),
            ),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bolha,
                  if (idQuestionario != null || flashcardsCriados > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 4),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (idQuestionario != null)
                            _AcaoIa(
                              icone: AppIcones.questionario,
                              rotulo: 'Abrir questionário',
                              aoTocar: aoAbrirQuestionario == null
                                  ? null
                                  : () => aoAbrirQuestionario!(idQuestionario),
                            ),
                          if (flashcardsCriados > 0)
                            _AcaoIa(
                              icone: AppIcones.flashcards,
                              rotulo: flashcardsCriados == 1
                                  ? 'Revisar flashcard salvo'
                                  : 'Revisar $flashcardsCriados flashcards salvos',
                              aoTocar: aoRevisarFlashcards,
                            ),
                        ],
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

/// Ação ligada a uma resposta da IA: botão no tom violeta suave.
class _AcaoIa extends StatelessWidget {
  const _AcaoIa({
    required this.icone,
    required this.rotulo,
    required this.aoTocar,
  });

  final IconData icone;
  final String rotulo;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 44),
        backgroundColor: c.iaSuave,
        foregroundColor: c.iaTexto,
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
      onPressed: aoTocar,
      icon: Icon(icone, size: 18),
      label: Text(rotulo),
    );
  }
}
