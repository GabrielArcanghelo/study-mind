import 'package:flutter/material.dart';

/// Escolha de tema do aluno. É uma preferência do aparelho, não da conta.
enum PreferenciaTema {
  sistema('Sistema'),
  claro('Claro'),
  escuro('Escuro');

  const PreferenciaTema(this.rotulo);

  final String rotulo;

  ThemeMode paraThemeMode() => switch (this) {
    PreferenciaTema.sistema => ThemeMode.system,
    PreferenciaTema.claro => ThemeMode.light,
    PreferenciaTema.escuro => ThemeMode.dark,
  };

  /// Valor ausente ou desconhecido volta para [sistema], o padrão.
  static PreferenciaTema deTexto(String? texto) =>
      PreferenciaTema.values.firstWhere(
        (p) => p.name == texto,
        orElse: () => PreferenciaTema.sistema,
      );
}
