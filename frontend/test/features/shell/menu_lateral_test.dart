import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/theme/app_tema.dart';
import 'package:study_mind/features/shell/presentation/shell_screen.dart';
import 'package:study_mind/features/shell/presentation/widgets/menu_lateral.dart';

void main() {
  testWidgets(
    'MenuLateral não estoura (sem RenderFlex overflow) com celular na horizontal',
    (tester) async {
      // Simula um celular na horizontal (ex.: 800 x 320 dp, descontando barras).
      tester.view.physicalSize = const Size(800, 300);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      var selecionado = 0;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTema.claro,
            home: Scaffold(
              body: Row(
                children: [
                  MenuLateral(
                    destinos: ShellScreen.destinos,
                    indiceAtual: selecionado,
                    aoSelecionar: (indice) => selecionado = indice,
                  ),
                  const Expanded(child: SizedBox()),
              ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Nenhum RenderFlex overflow (faixa preta e amarela).
      expect(tester.takeException(), isNull);
      expect(find.text('Início'), findsOneWidget);
      expect(find.text('Ver perfil'), findsOneWidget);
    },
  );
}
