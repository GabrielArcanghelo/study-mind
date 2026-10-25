import 'package:flutter/material.dart';

import '../../core/theme/app_medidas.dart';
import '../../core/theme/cores_study_mind.dart';

/// Família de cor de um ícone (seção 5 do design): azul = navegação/ações,
/// violeta = IA, laranja = motivação, verde = progresso, coral = erro,
/// cinza = utilidades.
enum TomFuncao { primaria, ia, chama, sucesso, erro, neutro }

/// Par (fundo suave, cor do ícone) de cada família.
({Color fundo, Color frente}) coresDoTom(TomFuncao tom, CoresStudyMind c) =>
    switch (tom) {
      TomFuncao.primaria => (fundo: c.primariaSuave, frente: c.primaria),
      TomFuncao.ia => (fundo: c.iaSuave, frente: c.ia),
      TomFuncao.chama => (fundo: c.chamaSuave, frente: c.chama),
      TomFuncao.sucesso => (fundo: c.sucessoSuave, frente: c.sucessoTexto),
      TomFuncao.erro => (fundo: c.erroSuave, frente: c.erroTexto),
      TomFuncao.neutro => (fundo: c.trilho, frente: c.texto2),
    };

/// Ícone dentro de um quadrado de cantos arredondados, no tom suave da cor
/// da função. Usado em cartões de lista (40–44 px), avisos e estados vazios
/// (104–112 px).
class IconeEmQuadrado extends StatelessWidget {
  const IconeEmQuadrado({
    super.key,
    required this.icone,
    this.tom = TomFuncao.primaria,
    this.tamanho = 42,
    this.fundo,
    this.cor,
  });

  /// Versão grande dos estados vazios e telas de aviso.
  const IconeEmQuadrado.grande({
    super.key,
    required this.icone,
    this.tom = TomFuncao.primaria,
    this.fundo,
    this.cor,
  }) : tamanho = 108;

  final IconData icone;
  final TomFuncao tom;
  final double tamanho;

  /// Sobrescrevem o tom (ex.: cor da matéria).
  final Color? fundo;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    final cores = coresDoTom(tom, context.coresSM);
    final grande = tamanho >= 80;
    final raio = grande
        ? 34.0
        : tamanho >= 40
        ? AppRaios.icone + 1
        : AppRaios.icone - 2;
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        color: fundo ?? cores.fundo,
        borderRadius: BorderRadius.circular(raio),
      ),
      alignment: Alignment.center,
      child: Icon(
        icone,
        size: grande ? tamanho * 0.42 : tamanho * 0.5,
        color: cor ?? cores.frente,
      ),
    );
  }
}
