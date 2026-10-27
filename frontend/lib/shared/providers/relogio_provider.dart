import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Relógio usado para medir o tempo de resposta (flashcards e questões).
/// Os testes o substituem para simular a passagem do tempo.
final relogioProvider = Provider<DateTime Function()>((ref) => DateTime.now);
