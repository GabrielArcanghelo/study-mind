import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_mind/core/theme/app_tema.dart';
import 'package:study_mind/core/theme/preferencia_tema.dart';
import 'package:study_mind/core/theme/tema_provider.dart';
import 'package:study_mind/features/perfil/presentation/widgets/seletor_tema.dart';

Future<ProviderContainer> _container([
  Map<String, Object> inicial = const {},
]) async {
  SharedPreferences.setMockInitialValues(inicial);
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(c.dispose);
  return c;
}

class _App extends ConsumerWidget {
  const _App();

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    theme: AppTema.claro,
    darkTheme: AppTema.escuro,
    themeMode: ref.watch(temaProvider).paraThemeMode(),
    home: Scaffold(
      body: Builder(
        builder: (c) => Column(
          children: [Text(Theme.of(c).brightness.name), const SeletorTema()],
        ),
      ),
    ),
  );
}

void main() {
  group('preferência', () {
    test('o padrão é Sistema', () async {
      final c = await _container();
      expect(c.read(temaProvider), PreferenciaTema.sistema);
    });

    test('valor inválido volta para Sistema', () async {
      final c = await _container({chavePreferenciaTema: 'roxo'});
      expect(c.read(temaProvider), PreferenciaTema.sistema);
    });

    test('é salva e lida de volta', () async {
      final c = await _container();
      await c.read(temaProvider.notifier).escolher(PreferenciaTema.escuro);
      expect(c.read(temaProvider), PreferenciaTema.escuro);

      // Novo container com as mesmas preferências = app reaberto.
      final prefs = await SharedPreferences.getInstance();
      final c2 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(c2.dispose);
      expect(c2.read(temaProvider), PreferenciaTema.escuro);
    });
  });

  group('widget', () {
    testWidgets('Sistema segue o tema do sistema operacional', (tester) async {
      final c = await _container();
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const _App()),
      );
      expect(find.text('dark'), findsOneWidget);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(find.text('light'), findsOneWidget);
    });

    testWidgets('trocar no seletor muda o tema na hora', (tester) async {
      final c = await _container();
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const _App()),
      );
      expect(find.text('light'), findsOneWidget);

      await tester.tap(find.text('Escuro'));
      await tester.pumpAndSettle();
      expect(find.text('dark'), findsOneWidget);

      await tester.tap(find.text('Claro'));
      await tester.pumpAndSettle();
      expect(find.text('light'), findsOneWidget);
    });
  });
}
