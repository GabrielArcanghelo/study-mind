import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/theme/cores_study_mind.dart';
import 'package:study_mind/core/theme/nivel_dominio.dart';
import 'package:study_mind/features/sessoes/data/regras_sessao.dart';
import 'package:study_mind/features/sessoes/presentation/estilo/cores_situacao.dart';

void main() {
  const c = CoresStudyMind.claro;

  test('atrasada é laranja e perdida é coral', () {
    expect(
      coresDaSituacao(SituacaoSessao.atrasada, c),
      CoresEtiqueta(fundo: c.chamaSuave, texto: c.atencaoTexto),
    );
    expect(
      coresDaSituacao(SituacaoSessao.perdida, c),
      CoresEtiqueta(fundo: c.erroSuave, texto: c.erroTexto),
    );
    expect(
      coresDaSituacao(SituacaoSessao.atrasada, c),
      isNot(coresDaSituacao(SituacaoSessao.perdida, c)),
    );
  });

  test('agendada e cancelada são neutras', () {
    for (final s in [SituacaoSessao.agendada, SituacaoSessao.cancelada]) {
      expect(
        coresDaSituacao(s, c),
        CoresEtiqueta(fundo: c.trilho, texto: c.texto2),
      );
    }
  });

  test('em andamento e hora de começar usam a primária', () {
    for (final s in [
      SituacaoSessao.emAndamento,
      SituacaoSessao.horaDeComecar,
    ]) {
      expect(
        coresDaSituacao(s, c),
        CoresEtiqueta(fundo: c.primaria, texto: c.noPrimaria),
      );
    }
  });

  test('concluída é verde; limite e tempo esgotado são de atenção', () {
    expect(
      coresDaSituacao(SituacaoSessao.concluida, c),
      CoresEtiqueta(fundo: c.sucessoSuave, texto: c.sucessoForte),
    );
    for (final s in [
      SituacaoSessao.limiteAtingido,
      SituacaoSessao.tempoEsgotado,
    ]) {
      expect(coresDaSituacao(s, c).fundo, c.chamaSuave);
    }
  });

  test('toda situação tem cores, também no tema escuro', () {
    for (final s in SituacaoSessao.values) {
      expect(coresDaSituacao(s, CoresStudyMind.escuro), isA<CoresEtiqueta>());
    }
  });
}
