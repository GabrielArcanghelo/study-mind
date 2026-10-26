import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/theme/tema_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Carrega os nomes de meses/dias em português para o `DateFormat('pt_BR')`.
  await initializeDateFormatting('pt_BR');
  // Lê a preferência de tema antes da primeira frame: o app já abre no tema
  // escolhido, sem piscar no tema errado.
  final preferencias = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferencias)],
      child: const StudyMindApp(),
    ),
  );
}
