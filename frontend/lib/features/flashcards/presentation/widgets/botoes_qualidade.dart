import 'package:flutter/material.dart';

import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/nivel_dominio.dart';
import '../../data/models/qualidade_revisao.dart';

/// Cores de cada botão de avaliação (seção 2.5 do design). Função pura.
CoresEtiqueta coresDaQualidade(QualidadeRevisao qualidade, CoresStudyMind c) =>
    switch (qualidade) {
      QualidadeRevisao.naoLembrei => CoresEtiqueta(
        fundo: c.erroSuave,
        texto: c.erroTexto,
      ),
      QualidadeRevisao.dificil => CoresEtiqueta(
        fundo: c.chamaSuave,
        texto: c.atencaoTexto,
      ),
      QualidadeRevisao.bom => CoresEtiqueta(
        fundo: c.primaria,
        texto: c.noPrimaria,
      ),
      QualidadeRevisao.facil => CoresEtiqueta(
        fundo: c.sucessoForte,
        texto: c.noSucessoForte,
      ),
    };

/// Os 4 botões de avaliação depois de ver a resposta, lado a lado
/// (altura 68), cada um na cor do seu significado.
///
/// O design mostra o intervalo embaixo do rótulo ("amanhã", "2 dias"); o
/// app não calcula a próxima data antes de enviar, então só o rótulo aparece.
class BotoesQualidade extends StatelessWidget {
  const BotoesQualidade({
    super.key,
    required this.habilitado,
    required this.aoEscolher,
  });

  final bool habilitado;
  final ValueChanged<QualidadeRevisao> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final tema = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Como foi lembrar desta resposta?',
          style: tema.textTheme.titleSmall?.copyWith(color: c.texto2),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final (i, qualidade) in QualidadeRevisao.values.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _BotaoQualidade(
                  qualidade: qualidade,
                  cores: coresDaQualidade(qualidade, c),
                  aoTocar: habilitado ? () => aoEscolher(qualidade) : null,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _BotaoQualidade extends StatelessWidget {
  const _BotaoQualidade({
    required this.qualidade,
    required this.cores,
    required this.aoTocar,
  });

  final QualidadeRevisao qualidade;
  final CoresEtiqueta cores;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 68),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        backgroundColor: cores.fundo,
        foregroundColor: cores.texto,
        disabledBackgroundColor: cores.fundo.withValues(alpha: 0.5),
        disabledForegroundColor: cores.texto.withValues(alpha: 0.6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRaios.cartao),
        ),
      ),
      onPressed: aoTocar,
      child: Text(
        qualidade.rotulo,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: AppFontes.titulos,
          fontWeight: FontWeight.w700,
          fontSize: 15,
          height: 1.15,
        ),
      ),
    );
  }
}
