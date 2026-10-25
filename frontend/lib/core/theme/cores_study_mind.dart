import 'package:flutter/material.dart';

import 'app_cores.dart';

/// Cores do Study Mind que o `ColorScheme` do Material não tem: sucesso,
/// chama (sequência), IA, tons suaves e neutros do design.
///
/// Fica no tema como `ThemeExtension`, com uma versão clara e uma escura.
/// As telas leem `context.coresSM` e não precisam saber em qual tema estão.
@immutable
class CoresStudyMind extends ThemeExtension<CoresStudyMind> {
  const CoresStudyMind({
    required this.primaria,
    required this.noPrimaria,
    required this.primariaSuave,
    required this.primariaTextoSuave,
    required this.sucesso,
    required this.sucessoTexto,
    required this.sucessoForte,
    required this.noSucessoForte,
    required this.sucessoSuave,
    required this.chama,
    required this.chamaTexto,
    required this.chamaSuave,
    required this.atencaoTexto,
    required this.ia,
    required this.noIa,
    required this.iaTexto,
    required this.iaSuave,
    required this.erro,
    required this.erroTexto,
    required this.erroSuave,
    required this.erroBotao,
    required this.noErroBotao,
    required this.tinta,
    required this.texto2,
    required this.textoSuave,
    required this.borda,
    required this.bordaCampo,
    required this.trilho,
    required this.abasFundo,
    required this.abaAtiva,
    required this.fundo,
    required this.superficie,
    required this.alca,
    required this.sombraAba,
    required this.sobrePrimariaSuave,
    required this.sobreSucessoSuave,
  });

  final Color primaria;
  final Color noPrimaria;
  final Color primariaSuave;
  final Color primariaTextoSuave;
  final Color sucesso;
  final Color sucessoTexto;
  final Color sucessoForte;
  final Color noSucessoForte;
  final Color sucessoSuave;
  final Color chama;
  final Color chamaTexto;
  final Color chamaSuave;

  /// Texto laranja-escuro de "Atrasada", "Tempo esgotado" e "Difícil".
  final Color atencaoTexto;
  final Color ia;
  final Color noIa;
  final Color iaTexto;
  final Color iaSuave;
  final Color erro;
  final Color erroTexto;
  final Color erroSuave;
  final Color erroBotao;
  final Color noErroBotao;
  final Color tinta;
  final Color texto2;
  final Color textoSuave;
  final Color borda;
  final Color bordaCampo;
  final Color trilho;
  final Color abasFundo;
  final Color abaAtiva;
  final Color fundo;
  final Color superficie;
  final Color alca;
  final Color sombraAba;
  final Color sobrePrimariaSuave;
  final Color sobreSucessoSuave;

  static const claro = CoresStudyMind(
    primaria: AppCores.primaria,
    noPrimaria: AppCores.branco,
    primariaSuave: AppCores.primariaSuave,
    primariaTextoSuave: AppCores.primariaTextoSuave,
    sucesso: AppCores.sucesso,
    sucessoTexto: AppCores.sucessoTexto,
    sucessoForte: AppCores.sucessoForte,
    noSucessoForte: AppCores.branco,
    sucessoSuave: AppCores.sucessoSuave,
    chama: AppCores.chama,
    chamaTexto: AppCores.chamaTexto,
    chamaSuave: AppCores.chamaSuave,
    atencaoTexto: AppCores.atencaoTexto,
    ia: AppCores.ia,
    noIa: AppCores.branco,
    iaTexto: AppCores.iaTexto,
    iaSuave: AppCores.iaSuave,
    erro: AppCores.erro,
    erroTexto: AppCores.erroTexto,
    erroSuave: AppCores.erroSuave,
    erroBotao: AppCores.erroBotao,
    noErroBotao: AppCores.branco,
    tinta: AppCores.tinta,
    texto2: AppCores.texto2,
    textoSuave: AppCores.textoSuave,
    borda: AppCores.borda,
    bordaCampo: AppCores.bordaCampo,
    trilho: AppCores.trilho,
    abasFundo: AppCores.abasFundo,
    abaAtiva: AppCores.superficie,
    fundo: AppCores.fundo,
    superficie: AppCores.superficie,
    alca: AppCores.alca,
    sombraAba: AppCores.sombraAba,
    sobrePrimariaSuave: AppCores.sobrePrimariaSuave,
    sobreSucessoSuave: AppCores.sobreSucessoSuave,
  );

  static const escuro = CoresStudyMind(
    primaria: AppCores.primariaNoEscuro,
    noPrimaria: AppCores.fundoEscuro,
    primariaSuave: AppCores.primariaSuaveEscura,
    primariaTextoSuave: AppCores.primariaTextoSuaveEscura,
    sucesso: AppCores.sucessoEscuro,
    sucessoTexto: AppCores.sucessoTextoEscuro,
    sucessoForte: AppCores.sucessoEscuro,
    noSucessoForte: AppCores.fundoEscuro,
    sucessoSuave: AppCores.sucessoSuaveEscuro,
    chama: AppCores.chamaEscura,
    chamaTexto: AppCores.chamaTextoEscura,
    chamaSuave: AppCores.chamaSuaveEscura,
    atencaoTexto: AppCores.chamaTextoEscura,
    ia: AppCores.iaEscura,
    noIa: AppCores.fundoEscuro,
    iaTexto: AppCores.iaTextoEscura,
    iaSuave: AppCores.iaSuaveEscura,
    erro: AppCores.erroEscuro,
    erroTexto: AppCores.erroTextoEscuro,
    erroSuave: AppCores.erroSuaveEscuro,
    erroBotao: AppCores.erroBotaoEscuro,
    noErroBotao: AppCores.fundoEscuro,
    tinta: AppCores.textoEscuro,
    texto2: AppCores.textoEscuro2,
    textoSuave: AppCores.textoEscuroSuave,
    borda: AppCores.bordaEscura,
    bordaCampo: AppCores.bordaCampoEscura,
    trilho: AppCores.trilhoEscuro,
    abasFundo: AppCores.chipEscuro,
    abaAtiva: AppCores.trilhoEscuro,
    fundo: AppCores.fundoEscuro,
    superficie: AppCores.superficieEscura,
    alca: AppCores.alcaEscura,
    sombraAba: AppCores.sombraAba,
    sobrePrimariaSuave: AppCores.primariaSuaveEscura,
    sobreSucessoSuave: AppCores.sucessoSuaveEscuro,
  );

  @override
  CoresStudyMind copyWith() => this;

  /// Na troca de tema as cores mudam de uma vez; não há animação entre os
  /// dois conjuntos, então basta escolher o mais próximo do fim.
  @override
  CoresStudyMind lerp(ThemeExtension<CoresStudyMind>? other, double t) {
    if (other is! CoresStudyMind) return this;
    return t < 0.5 ? this : other;
  }
}

/// Atalho: `context.coresSM.ia` em vez de
/// `Theme.of(context).extension<CoresStudyMind>()!.ia`.
extension CoresDoContexto on BuildContext {
  CoresStudyMind get coresSM =>
      Theme.of(this).extension<CoresStudyMind>() ?? CoresStudyMind.claro;
}
