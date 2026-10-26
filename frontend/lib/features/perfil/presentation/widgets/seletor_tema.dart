import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/preferencia_tema.dart';
import '../../../../core/theme/tema_provider.dart';

/// Cartão "Aparência" do Perfil: Sistema, Claro ou Escuro.
class SeletorTema extends ConsumerWidget {
  const SeletorTema({super.key});

  static const _icones = {
    PreferenciaTema.sistema: AppIcones.temaSistema,
    PreferenciaTema.claro: AppIcones.temaClaro,
    PreferenciaTema.escuro: AppIcones.temaEscuro,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.coresSM;
    final atual = ref.watch(temaProvider);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRaios.folha - 4),
        side: BorderSide(color: c.borda),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Aparência', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Vale só para este aparelho.',
              style: TextStyle(color: c.textoSuave),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<PreferenciaTema>(
                showSelectedIcon: false,
                segments: [
                  for (final p in PreferenciaTema.values)
                    ButtonSegment(
                      value: p,
                      icon: Icon(_icones[p], size: 18),
                      label: Text(p.rotulo),
                    ),
                ],
                selected: {atual},
                onSelectionChanged: (escolha) =>
                    ref.read(temaProvider.notifier).escolher(escolha.first),
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith(
                    (e) => e.contains(WidgetState.selected)
                        ? c.primariaSuave
                        : null,
                  ),
                  foregroundColor: WidgetStateProperty.resolveWith(
                    (e) => e.contains(WidgetState.selected)
                        ? c.primariaTextoSuave
                        : c.texto2,
                  ),
                  side: WidgetStatePropertyAll(BorderSide(color: c.bordaCampo)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
