import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../materias/providers/materias_provider.dart';

/// "Matéria › Assunto" para o topo das telas de anotação. Usa os dados já
/// carregados das listas; enquanto não chegam, devolve `null` (a tela
/// aparece sem o caminho).
String? caminhoDoAssunto(WidgetRef ref, int materiaId, int assuntoId) {
  final materia = ref.watch(materiaProvider(materiaId)).value?.nome;
  final assunto = ref
      .watch(assuntosProvider(materiaId))
      .value
      ?.where((item) => item.id == assuntoId)
      .firstOrNull
      ?.nome;
  if (materia == null || assunto == null) return null;
  return '$materia › $assunto';
}
