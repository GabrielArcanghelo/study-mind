import 'package:flutter/material.dart';

import '../../../../shared/widgets/carregando.dart';

/// Primeira tela: aparece enquanto o app verifica se há sessão salva.
///
/// Não navega sozinha. Quando o `authProvider` sai do estado "verificando",
/// o redirect do go_router leva para o login ou para o Início.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.psychology_alt,
              size: 96,
              color: tema.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text('Study Mind', style: tema.textTheme.headlineMedium),
            const SizedBox(height: 32),
            const Carregando(),
          ],
        ),
      ),
    );
  }
}
