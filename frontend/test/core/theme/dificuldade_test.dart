import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/theme/cores_study_mind.dart';
import 'package:study_mind/core/theme/dificuldade.dart';
import 'package:study_mind/core/theme/nivel_dominio.dart';

void main() {
  group('Dificuldade', () {
    test('valores da API e rótulos em português', () {
      expect(Dificuldade.facil.valorApi, 'facil');
      expect(Dificuldade.medio.valorApi, 'medio');
      expect(Dificuldade.dificil.valorApi, 'dificil');
      expect(Dificuldade.dificil.rotulo, 'Difícil');
    });

    test('o padrão é médio', () {
      expect(Dificuldade.padrao, Dificuldade.medio);
    });

    test('daApi converte e devolve null para ausente ou desconhecido', () {
      expect(Dificuldade.daApi('facil'), Dificuldade.facil);
      expect(Dificuldade.daApi('dificil'), Dificuldade.dificil);
      expect(Dificuldade.daApi(null), isNull);
      expect(Dificuldade.daApi('extremo'), isNull);
    });

    test('nível ausente aparece como "Não informada"', () {
      expect(rotuloDaDificuldade(null), 'Não informada');
      expect(rotuloDaDificuldade(Dificuldade.medio), 'Médio');
    });
  });

  group('coresDaDificuldade', () {
    const c = CoresStudyMind.claro;

    test('cada nível usa a cor de função certa', () {
      expect(
        coresDaDificuldade(Dificuldade.facil, c),
        CoresEtiqueta(fundo: c.sucessoSuave, texto: c.sucessoForte),
      );
      expect(
        coresDaDificuldade(Dificuldade.medio, c),
        CoresEtiqueta(fundo: c.chamaSuave, texto: c.chamaTexto),
      );
      expect(
        coresDaDificuldade(Dificuldade.dificil, c),
        CoresEtiqueta(fundo: c.erroSuave, texto: c.erroTexto),
      );
      expect(
        coresDaDificuldade(null, c),
        CoresEtiqueta(fundo: c.trilho, texto: c.textoSuave),
      );
    });
  });
}
