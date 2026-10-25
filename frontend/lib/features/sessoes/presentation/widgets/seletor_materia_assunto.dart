import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';
import '../../providers/sessoes_provider.dart';

/// Dois menus em cascata: matéria e, depois, um assunto dela.
///
/// A sessão no back-end guarda só o `id_assunto`; a matéria serve para
/// filtrar os assuntos. Matérias sem assunto aparecem desabilitadas.
class SeletorMateriaAssunto extends StatelessWidget {
  const SeletorMateriaAssunto({
    super.key,
    required this.catalogo,
    required this.materiaId,
    required this.assuntoId,
    required this.aoEscolherMateria,
    required this.aoEscolherAssunto,
    this.habilitado = true,
  });

  final CatalogoAssuntos catalogo;
  final int? materiaId;
  final int? assuntoId;
  final ValueChanged<int?> aoEscolherMateria;
  final ValueChanged<AssuntoDoCatalogo?> aoEscolherAssunto;
  final bool habilitado;

  @override
  Widget build(BuildContext context) {
    final assuntos =
        catalogo.materias
            .where((materia) => materia.id == materiaId)
            .firstOrNull
            ?.assuntos ??
        const <AssuntoDoCatalogo>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CampoComRotulo(
          rotulo: 'Matéria',
          child: DropdownButtonFormField<int>(
            initialValue: materiaId,
            isExpanded: true,
            icon: const Icon(AppIcones.expandir, size: 20),
            validator: (valor) => valor == null ? 'Escolha a matéria.' : null,
            onChanged: habilitado ? aoEscolherMateria : null,
            items: [
              for (final materia in catalogo.materias)
                DropdownMenuItem(
                  value: materia.id,
                  enabled: materia.assuntos.isNotEmpty,
                  child: Text(
                    materia.assuntos.isEmpty
                        ? '${materia.nome} (sem assuntos)'
                        : materia.nome,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        CampoComRotulo(
          rotulo: 'Assunto',
          child: DropdownButtonFormField<int>(
            // Trocar de matéria recria o campo, limpando o assunto escolhido.
            key: ValueKey(materiaId),
            initialValue: assuntoId,
            isExpanded: true,
            icon: const Icon(AppIcones.expandir, size: 20),
            decoration: InputDecoration(
              helperText: materiaId == null
                  ? 'Escolha a matéria primeiro.'
                  : null,
            ),
            validator: (valor) => valor == null ? 'Escolha o assunto.' : null,
            onChanged: habilitado && materiaId != null
                ? (id) => aoEscolherAssunto(
                    assuntos.where((a) => a.assuntoId == id).firstOrNull,
                  )
                : null,
            items: [
              for (final assunto in assuntos)
                DropdownMenuItem(
                  value: assunto.assuntoId,
                  child: Text(
                    assunto.assuntoNome,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
