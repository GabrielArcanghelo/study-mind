import 'package:flutter/material.dart';

import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../data/models/questionario.dart';

/// Letra da alternativa: A, B, C...
String letraDaAlternativa(int indice) => String.fromCharCode(65 + indice);

/// Uma questão para responder: "QUESTÃO N", o enunciado e as alternativas
/// como cartões A–D (escolha única).
class CartaoQuestao extends StatelessWidget {
  const CartaoQuestao({
    super.key,
    required this.numero,
    required this.questao,
    required this.escolhida,
    required this.habilitado,
    required this.aoEscolher,
  });

  final int numero;
  final Questao questao;
  final String? escolhida;
  final bool habilitado;
  final ValueChanged<String> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: c.borda),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'QUESTÃO $numero',
              style: tema.textTheme.labelSmall?.copyWith(
                color: escolhida == null ? c.textoSuave : c.primaria,
              ),
            ),
            const SizedBox(height: 8),
            Text(questao.enunciado, style: tema.textTheme.titleLarge),
            const SizedBox(height: 14),
            // O valor de cada opção é o TEXTO da alternativa, que é o que o
            // back-end compara com o gabarito.
            RadioGroup<String>(
              groupValue: escolhida,
              onChanged: (valor) {
                if (valor != null) aoEscolher(valor);
              },
              child: Column(
                children: [
                  for (final (i, alternativa) in questao.alternativas.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _Alternativa(
                        letra: letraDaAlternativa(i),
                        texto: alternativa,
                        selecionada: alternativa == escolhida,
                        habilitado: habilitado,
                        aoTocar: () => aoEscolher(alternativa),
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

class _Alternativa extends StatelessWidget {
  const _Alternativa({
    required this.letra,
    required this.texto,
    required this.selecionada,
    required this.habilitado,
    required this.aoTocar,
  });

  final String letra;
  final String texto;
  final bool selecionada;
  final bool habilitado;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final tema = Theme.of(context);
    final raio = BorderRadius.circular(AppRaios.cartao);
    final corLetra = selecionada ? c.primaria : c.textoSuave;
    return Material(
      color: selecionada ? c.primariaSuave : c.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: raio,
        side: BorderSide(
          color: selecionada ? c.primaria : c.borda,
          width: selecionada ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: raio,
        onTap: habilitado ? aoTocar : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 14, 4),
            child: Row(
              children: [
                Radio<String>(value: texto, enabled: habilitado),
                Text(
                  letra,
                  style: TextStyle(
                    fontFamily: AppFontes.titulos,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: corLetra,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    texto,
                    style: tema.textTheme.bodyLarge?.copyWith(
                      height: 1.35,
                      fontWeight: selecionada ? FontWeight.w600 : null,
                      color: selecionada ? c.primariaTextoSuave : c.tinta,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
