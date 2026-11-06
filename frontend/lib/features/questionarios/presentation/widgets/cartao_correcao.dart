import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/nivel_dominio.dart';
import '../../../../core/utils/banca.dart';
import '../../../../shared/widgets/etiqueta_status.dart';
import '../../data/models/questionario.dart';
import '../../data/models/resultado_questionario.dart';

/// Uma questão já corrigida: a alternativa certa em verde, a escolha errada
/// do aluno em coral e a explicação da IA em violeta.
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
    final c = context.coresSM;
    final detalhe = this.detalhe;
    final acertou = detalhe?.correta ?? false;

    // Correta = verde + ✓; errada = coral + ✕; em branco = neutra + —.
    final (situacao, icone, cores) = escolhida == null
        ? (
            'Em branco',
            AppIcones.remover,
            CoresEtiqueta(fundo: c.trilho, texto: c.texto2),
          )
        : acertou
        ? (
            'Você acertou',
            AppIcones.confirmar,
            CoresEtiqueta(fundo: c.sucessoSuave, texto: c.sucessoForte),
          )
        : (
            'Você errou',
            AppIcones.fechar,
            CoresEtiqueta(fundo: c.erroSuave, texto: c.erroTexto),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: c.borda),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EtiquetaStatus(
                  texto: 'Questão $numero · $situacao',
                  cores: cores,
                  icone: icone,
                ),
                const SizedBox(height: 12),
                Text(questao.enunciado, style: tema.textTheme.titleLarge),
                const SizedBox(height: 14),
                for (final (i, alternativa) in questao.alternativas.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _Alternativa(
                      letra: letraDaAlternativa(questao.alternativas, i),
                      texto: alternativa,
                      correta: alternativa == detalhe?.alternativaCorreta,
                      escolhida: alternativa == escolhida,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (detalhe?.explicacao case final explicacao?) ...[
          const SizedBox(height: 10),
          _Explicacao(texto: explicacao),
        ],
      ],
    );
  }
}

class _Alternativa extends StatelessWidget {
  const _Alternativa({
    required this.letra,
    required this.texto,
    required this.correta,
    required this.escolhida,
  });

  final String letra;
  final String texto;
  final bool correta;
  final bool escolhida;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final tema = Theme.of(context);
    final (fundo, borda, frente, icone, rotulo) = switch ((
      correta,
      escolhida,
    )) {
      (true, true) => (
        c.sucessoSuave,
        c.sucesso,
        c.sucessoForte,
        AppIcones.confirmar,
        'Sua resposta · correta',
      ),
      (true, false) => (
        c.sucessoSuave,
        c.sucesso,
        c.sucessoForte,
        AppIcones.confirmar,
        'Resposta correta',
      ),
      (false, true) => (
        c.erroSuave,
        c.erro,
        c.erroTexto,
        AppIcones.fechar,
        'Sua resposta',
      ),
      (false, false) => (c.superficie, c.borda, c.textoSuave, null, null),
    };
    final destacada = rotulo != null;

    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(AppRaios.cartao),
        border: Border.all(color: borda, width: destacada ? 2 : 1),
      ),
      child: Row(
        children: [
          Text(
            letra,
            style: TextStyle(
              fontFamily: AppFontes.titulos,
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: frente,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              texto,
              style: tema.textTheme.bodyLarge?.copyWith(
                height: 1.35,
                color: c.tinta,
              ),
            ),
          ),
          if (rotulo != null) ...[
            const SizedBox(width: 8),
            Icon(icone, size: 16, color: frente),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                rotulo,
                textAlign: TextAlign.right,
                style: tema.textTheme.bodySmall?.copyWith(
                  color: frente,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Explicação gerada pela IA, no tom violeta.
class _Explicacao extends StatelessWidget {
  const _Explicacao({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final tema = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.iaSuave,
        borderRadius: BorderRadius.circular(AppRaios.destaque),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(AppIcones.ia, size: 15, color: c.iaTexto),
              const SizedBox(width: 6),
              Text(
                'EXPLICAÇÃO',
                style: tema.textTheme.labelSmall?.copyWith(color: c.iaTexto),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            texto,
            style: tema.textTheme.bodyMedium?.copyWith(
              height: 1.6,
              color: c.texto2,
            ),
          ),
        ],
      ),
    );
  }
}
