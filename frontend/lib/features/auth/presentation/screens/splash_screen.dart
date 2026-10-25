import 'package:flutter/material.dart';

import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/logo_study_mind.dart';

/// Primeira tela: aparece enquanto o app verifica se há sessão salva.
///
/// Não navega sozinha. Quando o `authProvider` sai do estado "verificando",
/// o redirect do go_router leva para o login ou para o Início.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    return Scaffold(
      backgroundColor: c.primaria,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LogoStudyMind(tamanho: 96, fundo: c.noPrimaria, traco: c.primaria),
            const SizedBox(height: 24),
            Text(
              'Study Mind',
              style: TextStyle(
                fontFamily: AppFontes.titulos,
                fontWeight: FontWeight.w800,
                fontSize: 32,
                letterSpacing: -0.6,
                color: c.noPrimaria,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Seu estudo, no seu ritmo.',
              style: TextStyle(
                fontSize: 15,
                color: c.noPrimaria.withValues(alpha: 0.88),
              ),
            ),
            const SizedBox(height: 56),
            SizedBox(
              width: 120,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  minHeight: 6,
                  color: c.noPrimaria,
                  backgroundColor: c.noPrimaria.withValues(alpha: 0.2),
                  semanticsLabel: 'Carregando',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
