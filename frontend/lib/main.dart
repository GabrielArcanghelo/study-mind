import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Carrega os nomes de meses/dias em português para o `DateFormat('pt_BR')`.
  await initializeDateFormatting('pt_BR');
  runApp(const ProviderScope(child: StudyMindApp()));
}
