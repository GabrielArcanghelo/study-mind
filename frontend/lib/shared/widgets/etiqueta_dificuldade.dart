import 'package:flutter/material.dart';

import '../../core/theme/cores_study_mind.dart';
import '../../core/theme/dificuldade.dart';
import 'etiqueta_status.dart';

/// Etiqueta com o nível de dificuldade de um flashcard ou questionário
/// ("Não informada" para os criados antes do Bloco 15).
class EtiquetaDificuldade extends StatelessWidget {
  const EtiquetaDificuldade({super.key, required this.dificuldade});

  final Dificuldade? dificuldade;

  @override
  Widget build(BuildContext context) {
    return EtiquetaStatus(
      texto: rotuloDaDificuldade(dificuldade),
      cores: coresDaDificuldade(dificuldade, context.coresSM),
    );
  }
}
