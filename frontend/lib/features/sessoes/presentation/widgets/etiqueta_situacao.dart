import 'package:flutter/material.dart';

import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/nivel_dominio.dart';
import '../../../../shared/widgets/etiqueta_status.dart';
import '../../data/regras_sessao.dart';
import '../estilo/cores_situacao.dart';

/// Etiqueta (pílula) com a situação da sessão ("Atrasada", "Concluída"...),
/// nas cores de `coresDaSituacao()`.
///
/// [sobreDestaque]: a etiqueta está sobre um cartão azul (ex.: "Hora de
/// começar"), então vira branca com texto azul para continuar legível.
class EtiquetaSituacao extends StatelessWidget {
  const EtiquetaSituacao({
    super.key,
    required this.situacao,
    this.sobreDestaque = false,
  });

  final SituacaoSessao situacao;
  final bool sobreDestaque;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    return EtiquetaStatus(
      texto: situacao.rotulo,
      cores: sobreDestaque
          ? CoresEtiqueta(fundo: c.noPrimaria, texto: c.primariaTextoSuave)
          : coresDaSituacao(situacao, c),
    );
  }
}
