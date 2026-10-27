import 'cores_study_mind.dart';
import 'nivel_dominio.dart';

/// Nível de dificuldade da geração por IA, na Taxonomia de Bloom
/// (mesmos valores do back-end: `facil`, `medio`, `dificil`).
enum Dificuldade {
  facil('facil', 'Fácil', 'Lembrar e compreender: definições e conceitos.'),
  medio('medio', 'Médio', 'Aplicar: resolver e usar o conceito.'),
  dificil(
    'dificil',
    'Difícil',
    'Analisar e avaliar: comparar, justificar e achar erros.',
  );

  const Dificuldade(this.valorApi, this.rotulo, this.descricao);

  /// Texto enviado e recebido pela API.
  final String valorApi;
  final String rotulo;
  final String descricao;

  /// Padrão do back-end quando o campo não é enviado.
  static const padrao = medio;

  /// `null` para ausente ou desconhecido: registros antigos são
  /// "não informada", nunca recebem um valor inventado.
  static Dificuldade? daApi(String? valor) {
    for (final nivel in values) {
      if (nivel.valorApi == valor) return nivel;
    }
    return null;
  }
}

/// Rótulo mostrado nas listas; `null` é "Não informada" (itens antigos).
String rotuloDaDificuldade(Dificuldade? dificuldade) =>
    dificuldade?.rotulo ?? 'Não informada';

/// Cores da etiqueta: fácil em verde, médio em laranja, difícil em coral e
/// "não informada" em neutro (seção 2.5 do `design/DESIGN.md`).
CoresEtiqueta coresDaDificuldade(
  Dificuldade? dificuldade,
  CoresStudyMind cores,
) {
  return switch (dificuldade) {
    Dificuldade.facil => CoresEtiqueta(
      fundo: cores.sucessoSuave,
      texto: cores.sucessoForte,
    ),
    Dificuldade.medio => CoresEtiqueta(
      fundo: cores.chamaSuave,
      texto: cores.chamaTexto,
    ),
    Dificuldade.dificil => CoresEtiqueta(
      fundo: cores.erroSuave,
      texto: cores.erroTexto,
    ),
    null => CoresEtiqueta(fundo: cores.trilho, texto: cores.textoSuave),
  };
}
