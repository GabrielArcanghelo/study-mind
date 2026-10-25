import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/theme/paleta_materias.dart';

void main() {
  group('coresDaMateria', () {
    test('cor da paleta nova volta ela mesma', () {
      expect(coresDaMateria('#2F9E44').nome, 'Verde');
      expect(coresDaMateria('#2f9e44').nome, 'Verde');
    });

    test('cor da paleta antiga é exibida pela equivalente da nova', () {
      expect(coresDaMateria('#1E88E5').hex, '#4263EB');
      expect(coresDaMateria('#FB8C00').nome, 'Laranja');
      expect(coresDaMateria('#FDD835').nome, 'Âmbar');
      expect(coresDaMateria('#E53935').nome, 'Rosa');
      expect(coresDaMateria('#D81B60').nome, 'Rosa');
      // Roxo é reservado para a IA: vira Grafite.
      expect(coresDaMateria('#5E35B1').nome, 'Grafite');
    });

    test('outra cor válida é mantida', () {
      final cores = coresDaMateria('#123456');
      expect(cores.cor, const Color(0xFF123456));
      expect(cores.nome, 'Personalizada');
    });

    test('vazio ou inválido usa a cor neutra', () {
      expect(coresDaMateria(null), coresMateriaSemCor);
      expect(coresDaMateria(''), coresMateriaSemCor);
      expect(coresDaMateria('azul'), coresMateriaSemCor);
    });

    test('a paleta não tem violeta e tem 8 cores', () {
      expect(paletaMaterias, hasLength(8));
      expect(paletaMaterias.map((c) => c.nome), isNot(contains('Violeta')));
    });
  });
}
