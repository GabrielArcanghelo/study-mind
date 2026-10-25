import 'package:flutter/widgets.dart';

/// Espaçamentos e raios do design (seção 4 do `design/DESIGN.md`).
/// Tudo em múltiplos de 4.
abstract final class AppEspacos {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  /// Margem lateral das telas no celular.
  static const double margemTela = 20;

  /// Espaço entre cartões de uma lista.
  static const double entreCartoes = 10;

  static const paddingTela = EdgeInsets.fromLTRB(20, 8, 20, 24);
}

abstract final class AppRaios {
  /// Campos e botões.
  static const double campo = 14;

  /// Cartões de lista.
  static const double cartao = 18;

  /// Cartões de destaque e seções.
  static const double destaque = 22;

  /// Folhas inferiores e diálogos.
  static const double folha = 28;

  /// Ícone dentro de um quadrado.
  static const double icone = 12;

  /// Pílulas (chips, etiquetas).
  static const double pilula = 999;

  /// Seletor de abas: por fora e por dentro.
  static const double abasFora = 16;
  static const double abasDentro = 12;

  static BorderRadius circular(double raio) => BorderRadius.circular(raio);
}

/// Famílias declaradas no `pubspec.yaml` (arquivos em `assets/fonts/`).
abstract final class AppFontes {
  /// Títulos, números e botões.
  static const titulos = 'PlusJakartaSans';

  /// Texto corrido, campos e rótulos.
  static const texto = 'Inter';
}
