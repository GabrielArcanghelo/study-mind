import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/theme/cores_study_mind.dart';
import 'package:study_mind/core/theme/nivel_dominio.dart';

void main() {
  group('nivelDeDominio', () {
    test('sem coeficiente é "semDados"', () {
      expect(nivelDeDominio(null), NivelDominio.semDados);
    });

    test('limites de cada faixa', () {
      expect(nivelDeDominio(0), NivelDominio.iniciante);
      expect(nivelDeDominio(39.9), NivelDominio.iniciante);
      expect(nivelDeDominio(40), NivelDominio.emProgresso);
      expect(nivelDeDominio(74.9), NivelDominio.emProgresso);
      expect(nivelDeDominio(75), NivelDominio.dominado);
      expect(nivelDeDominio(100), NivelDominio.dominado);
    });

    test('rótulos em português', () {
      expect(NivelDominio.iniciante.rotulo, 'Iniciante');
      expect(NivelDominio.emProgresso.rotulo, 'Em progresso');
      expect(NivelDominio.dominado.rotulo, 'Dominado');
    });
  });

  group('coresDoNivel', () {
    const c = CoresStudyMind.claro;

    test('cada nível usa a cor de função certa', () {
      expect(coresDoNivel(NivelDominio.iniciante, c).barra, c.erro);
      expect(coresDoNivel(NivelDominio.emProgresso, c).barra, c.chama);
      expect(coresDoNivel(NivelDominio.dominado, c).barra, c.sucesso);
      expect(
        coresDoNivel(NivelDominio.dominado, c).chip,
        CoresEtiqueta(fundo: c.sucessoSuave, texto: c.sucessoForte),
      );
      expect(
        coresDoNivel(NivelDominio.semDados, c).chip,
        CoresEtiqueta(fundo: c.trilho, texto: c.textoSuave),
      );
    });
  });
}
