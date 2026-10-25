import 'package:intl/intl.dart';

/// Formatadores de números para exibição em pt-BR.
abstract final class Formatadores {
  static final _percentual = NumberFormat('##0.#', 'pt_BR');

  /// Percentual de 0 a 100, sem o símbolo: `33.33` → `33,3`; `100.0` → `100`.
  static String percentual(double valor) => _percentual.format(valor);

  /// Duração em minutos: `45` → `45 min`; `90` → `1 h 30 min`; `120` → `2 h`.
  static String minutos(int total) {
    final horas = total ~/ 60;
    final resto = total % 60;
    if (horas == 0) return '$resto min';
    if (resto == 0) return '$horas h';
    return '$horas h $resto min';
  }
}
