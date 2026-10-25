import 'package:flutter/material.dart';

/// Tokens de cor do redesign v2 (seção 8 do `design/DESIGN.md`).
///
/// É o **único** arquivo do app com valores hexadecimais de cor. As telas não
/// usam estas constantes direto: leem o `ColorScheme` e a extensão
/// `CoresStudyMind` do tema, para que claro e escuro funcionem sozinhos.
abstract final class AppCores {
  // Função
  static const primaria = Color(0xFF3346D3);
  static const primariaEscura = Color(0xFF2536A8);
  static const primariaSuave = Color(0xFFEEF0FD);
  static const primariaTextoSuave = Color(0xFF24317F);
  static const sucesso = Color(0xFF0E9F6E);
  static const sucessoTexto = Color(0xFF047857);
  static const sucessoForte = Color(0xFF046C4E);
  static const sucessoSuave = Color(0xFFE7F7F0);
  static const chama = Color(0xFFF2711C);
  static const chamaTexto = Color(0xFF9A4309);
  static const chamaSuave = Color(0xFFFFF1E6);
  static const ia = Color(0xFF7A5AF8);
  static const iaTexto = Color(0xFF5B3FD6);
  static const iaSuave = Color(0xFFF2EEFF);
  static const erro = Color(0xFFDC3D43);
  static const erroTexto = Color(0xFFB42318);
  static const erroSuave = Color(0xFFFDECEC);
  static const erroBotao = Color(0xFFC62F35);

  /// Texto das etiquetas "Atrasada"/"Tempo esgotado"/"Difícil" (seção 2.5).
  static const atencaoTexto = Color(0xFF8A3C07);

  /// Intervalo embaixo do rótulo nos botões "Bom" e "Fácil" (seção 2.5).
  static const sobrePrimariaSuave = Color(0xFFDCE1FF);
  static const sobreSucessoSuave = Color(0xFFCFF3E4);

  // Neutros
  static const tinta = Color(0xFF121826);
  static const texto2 = Color(0xFF3A4254);
  static const textoSuave = Color(0xFF586174);
  static const bordaCampo = Color(0xFFCBD1E1);
  static const borda = Color(0xFFE4E7EF);
  static const trilho = Color(0xFFEEF0F5);
  static const abasFundo = Color(0xFFE9EBF2);
  static const fundo = Color(0xFFF5F6FA);
  static const superficie = Color(0xFFFFFFFF);
  static const branco = Color(0xFFFFFFFF);
  static const transparente = Color(0x00000000);
  static const veu = Color(0x8C000000); // preto 55%
  static const alca = Color(0xFFD5D9E3);
  static const sombraAba = Color(0x14121826); // rgba(18,24,38,0.08)

  // Escuro / modo foco
  static const fundoEscuro = Color(0xFF0E1220);
  static const superficieEscura = Color(0xFF161B2C);
  static const bordaEscura = Color(0xFF262C40);
  static const trilhoEscuro = Color(0xFF1F2539);
  static const chipEscuro = Color(0xFF1A2033);
  static const textoEscuro = Color(0xFFF2F4FA);
  static const textoEscuro2 = Color(0xFFDDE1EC);
  static const textoEscuroSuave = Color(0xFF9AA3BA);
  static const primariaNoEscuro = Color(0xFF7C8BFF);
  static const bordaCampoEscura = Color(0xFF3A4260);
  static const alcaEscura = Color(0xFF3A4260);

  // Versões das cores de função para o tema escuro (tons mais claros sobre
  // fundo escuro, para manter contraste ≥ 4,5:1).
  static const primariaSuaveEscura = Color(0xFF1E2550);
  static const primariaTextoSuaveEscura = Color(0xFFC9CFFF);
  static const sucessoEscuro = Color(0xFF34C38F);
  static const sucessoTextoEscuro = Color(0xFF6EE7B7);
  static const sucessoSuaveEscuro = Color(0xFF0F2E25);
  static const chamaEscura = Color(0xFFFF8A3D);
  static const chamaTextoEscura = Color(0xFFFDBA8C);
  static const chamaSuaveEscura = Color(0xFF3A220E);
  static const iaEscura = Color(0xFF9B82FF);
  static const iaTextoEscura = Color(0xFFC4B5FD);
  static const iaSuaveEscura = Color(0xFF2A2250);
  static const erroEscuro = Color(0xFFF2676B);
  static const erroTextoEscuro = Color(0xFFFCA5A5);
  static const erroSuaveEscuro = Color(0xFF3B1518);
  static const erroBotaoEscuro = Color(0xFFE5484D);
}
