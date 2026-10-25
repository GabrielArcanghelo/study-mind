import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'cores_study_mind.dart';

/// Par fundo/texto de uma etiqueta (chip, pílula).
@immutable
class CoresEtiqueta {
  const CoresEtiqueta({required this.fundo, required this.texto});

  final Color fundo;
  final Color texto;

  @override
  bool operator ==(Object other) =>
      other is CoresEtiqueta && other.fundo == fundo && other.texto == texto;

  @override
  int get hashCode => Object.hash(fundo, texto);
}

/// Faixas de domínio (seção 2.5 do `design/DESIGN.md`).
///
/// Limites definidos pelo autor: 0–39% Iniciante, 40–74% Em progresso,
/// 75%+ Dominado. Para mudar as faixas, mude **só** esta constante.
const limitesDominio = (emProgresso: 40.0, dominado: 75.0);

enum NivelDominio {
  semDados('Novo'),
  iniciante('Iniciante'),
  emProgresso('Em progresso'),
  dominado('Dominado');

  const NivelDominio(this.rotulo);
  final String rotulo;
}

/// Converte o coeficiente (0 a 100, ou `null` se nunca estudado) no nível.
NivelDominio nivelDeDominio(double? percentual) {
  if (percentual == null) return NivelDominio.semDados;
  if (percentual >= limitesDominio.dominado) return NivelDominio.dominado;
  if (percentual >= limitesDominio.emProgresso) return NivelDominio.emProgresso;
  return NivelDominio.iniciante;
}

/// Cores de um nível: a da barra/anel e o par do chip.
@immutable
class CoresNivel {
  const CoresNivel({required this.barra, required this.chip});

  final Color barra;
  final CoresEtiqueta chip;
}

CoresNivel coresDoNivel(NivelDominio nivel, CoresStudyMind cores) {
  return switch (nivel) {
    NivelDominio.iniciante => CoresNivel(
      barra: cores.erro,
      chip: CoresEtiqueta(fundo: cores.erroSuave, texto: cores.erroTexto),
    ),
    NivelDominio.emProgresso => CoresNivel(
      barra: cores.chama,
      chip: CoresEtiqueta(fundo: cores.chamaSuave, texto: cores.chamaTexto),
    ),
    NivelDominio.dominado => CoresNivel(
      barra: cores.sucesso,
      chip: CoresEtiqueta(fundo: cores.sucessoSuave, texto: cores.sucessoForte),
    ),
    NivelDominio.semDados => CoresNivel(
      barra: cores.trilho,
      chip: CoresEtiqueta(fundo: cores.trilho, texto: cores.textoSuave),
    ),
  };
}
