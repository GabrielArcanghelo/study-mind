import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/paleta_materias.dart';

/// Cores oferecidas para as matérias, no formato `#RRGGBB` que o back-end
/// guarda (coluna de 7 caracteres). É a paleta nova do design (seção 2.4):
/// o back-end só valida o formato, não uma lista fixa.
final paletaCoresMateria = [for (final cores in paletaMaterias) cores.hex];

final _formatoHex = RegExp(r'^#[0-9a-fA-F]{6}$');

/// Converte `#RRGGBB` em [Color]. Devolve `null` para vazio ou formato
/// inesperado.
Color? corDeHex(String? hex) {
  if (hex == null || !_formatoHex.hasMatch(hex)) return null;
  return Color(int.parse('FF${hex.substring(1)}', radix: 16));
}

/// Escolha da cor da matéria numa grade de 4 colunas, ou "Sem cor".
///
/// Uma matéria antiga (paleta anterior) aparece com a cor equivalente
/// marcada; o valor gravado só muda se o aluno escolher outra cor.
class SeletorCor extends StatelessWidget {
  const SeletorCor({
    super.key,
    required this.corSelecionada,
    required this.aoSelecionar,
  });

  final String? corSelecionada;
  final ValueChanged<String?> aoSelecionar;

  @override
  Widget build(BuildContext context) {
    final selecionada = corSelecionada == null
        ? null
        : coresDaMateria(corSelecionada).hex;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Linhas de 4 (e não GridView): o conteúdo do AlertDialog precisa
        // calcular a largura intrínseca, coisa que listas roláveis não fazem.
        for (var inicio = 0; inicio < paletaMaterias.length; inicio += 4)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                for (final (i, cores)
                    in paletaMaterias.skip(inicio).take(4).indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: _AmostraCor(
                        cores: cores,
                        selecionada: selecionada == cores.hex,
                        aoTocar: () => aoSelecionar(cores.hex),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 8),
        ChoiceChip(
          label: const Text('Sem cor'),
          selected: corSelecionada == null,
          onSelected: (_) => aoSelecionar(null),
        ),
      ],
    );
  }
}

class _AmostraCor extends StatelessWidget {
  const _AmostraCor({
    required this.cores,
    required this.selecionada,
    required this.aoTocar,
  });

  final CoresMateria cores;
  final bool selecionada;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final raio = BorderRadius.circular(16);
    return Semantics(
      button: true,
      selected: selecionada,
      label: 'Cor ${cores.nome}',
      child: Material(
        color: cores.cor,
        shape: RoundedRectangleBorder(
          borderRadius: raio,
          side: selecionada
              ? BorderSide(color: c.tinta, width: 3)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: raio,
          onTap: aoTocar,
          child: selecionada
              ? Icon(AppIcones.confirmar, size: 22, color: c.superficie)
              : null,
        ),
      ),
    );
  }
}
