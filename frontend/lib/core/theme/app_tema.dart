import 'package:flutter/material.dart';

/// Tema do app (Material 3), gerado a partir de uma única cor-semente.
abstract final class AppTema {
  static const Color _corSemente = Colors.indigo;

  static ThemeData get claro => _criar(Brightness.light);
  static ThemeData get escuro => _criar(Brightness.dark);

  static ThemeData _criar(Brightness brilho) {
    final cores = ColorScheme.fromSeed(
      seedColor: _corSemente,
      brightness: brilho,
    );
    final bordaArredondada = BorderRadius.circular(12);

    return ThemeData(
      colorScheme: cores,
      inputDecorationTheme: InputDecorationThemeData(
        border: OutlineInputBorder(borderRadius: bordaArredondada),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: bordaArredondada),
        ),
      ),
      cardTheme: CardThemeData(
        shape: RoundedRectangleBorder(borderRadius: bordaArredondada),
      ),
    );
  }
}
