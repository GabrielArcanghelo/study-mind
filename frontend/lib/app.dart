import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_tema.dart';
import 'core/theme/tema_provider.dart';

class StudyMindApp extends ConsumerWidget {
  const StudyMindApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Study Mind',
      debugShowCheckedModeBanner: false,
      theme: AppTema.claro,
      darkTheme: AppTema.escuro,
      themeMode: ref.watch(temaProvider).paraThemeMode(),
      routerConfig: ref.watch(routerProvider),
      // Textos dos componentes do Material (ex.: "Cancelar", calendário) em pt-BR.
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
