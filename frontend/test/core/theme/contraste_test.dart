import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/theme/cores_study_mind.dart';

double _contraste(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  // Pares (texto, fundo) usados nas telas. Texto normal exige >= 4,5:1.
  Map<String, (Color, Color)> pares(CoresStudyMind c) => {
    'tinta/fundo': (c.tinta, c.fundo),
    'tinta/superficie': (c.tinta, c.superficie),
    'texto2/superficie': (c.texto2, c.superficie),
    'textoSuave/superficie': (c.textoSuave, c.superficie),
    'textoSuave/fundo': (c.textoSuave, c.fundo),
    'primariaTextoSuave/primariaSuave': (c.primariaTextoSuave, c.primariaSuave),
    'primaria/superficie': (c.primaria, c.superficie),
    'noPrimaria/primaria': (c.noPrimaria, c.primaria),
    'sucessoTexto/sucessoSuave': (c.sucessoTexto, c.sucessoSuave),
    'sucessoTexto/superficie': (c.sucessoTexto, c.superficie),
    'noSucessoForte/sucessoForte': (c.noSucessoForte, c.sucessoForte),
    'chamaTexto/chamaSuave': (c.chamaTexto, c.chamaSuave),
    'atencaoTexto/chamaSuave': (c.atencaoTexto, c.chamaSuave),
    'iaTexto/iaSuave': (c.iaTexto, c.iaSuave),
    'iaTexto/superficie': (c.iaTexto, c.superficie),
    'noIa/ia': (c.noIa, c.ia),
    'erroTexto/erroSuave': (c.erroTexto, c.erroSuave),
    'erroTexto/superficie': (c.erroTexto, c.superficie),
    'noErroBotao/erroBotao': (c.noErroBotao, c.erroBotao),
  };

  for (final (nome, cores) in [
    ('claro', CoresStudyMind.claro),
    ('escuro', CoresStudyMind.escuro),
  ]) {
    test('contraste mínimo de 4,5:1 no tema $nome', () {
      pares(cores).forEach((par, cs) {
        expect(
          _contraste(cs.$1, cs.$2),
          greaterThanOrEqualTo(4.5),
          reason: '$par no tema $nome',
        );
      });
    });
  }
}
