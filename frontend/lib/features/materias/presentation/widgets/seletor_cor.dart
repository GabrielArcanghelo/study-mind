import 'package:flutter/material.dart';

/// Cores oferecidas para as matérias, no formato `#RRGGBB` que o back-end
/// guarda (coluna de 7 caracteres).
const paletaCoresMateria = [
  '#E53935',
  '#FB8C00',
  '#FDD835',
  '#43A047',
  '#00ACC1',
  '#1E88E5',
  '#5E35B1',
  '#D81B60',
];

final _formatoHex = RegExp(r'^#[0-9a-fA-F]{6}$');

/// Converte `#RRGGBB` em [Color]. Devolve `null` para vazio ou formato
/// inesperado (o back-end não valida a coluna).
Color? corDeHex(String? hex) {
  if (hex == null || !_formatoHex.hasMatch(hex)) return null;
  return Color(int.parse('FF${hex.substring(1)}', radix: 16));
}

/// Escolha da cor da matéria entre a paleta fixa, ou nenhuma.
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
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ChoiceChip(
          label: const Text('Sem cor'),
          selected: corSelecionada == null,
          onSelected: (_) => aoSelecionar(null),
        ),
        for (final hex in paletaCoresMateria)
          _BolinhaCor(
            hex: hex,
            selecionada: corSelecionada?.toUpperCase() == hex,
            aoTocar: () => aoSelecionar(hex),
          ),
      ],
    );
  }
}

class _BolinhaCor extends StatelessWidget {
  const _BolinhaCor({
    required this.hex,
    required this.selecionada,
    required this.aoTocar,
  });

  final String hex;
  final bool selecionada;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cor = corDeHex(hex)!;
    return Semantics(
      button: true,
      selected: selecionada,
      label: 'Cor $hex',
      child: InkResponse(
        onTap: aoTocar,
        radius: 24,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: cor,
            shape: BoxShape.circle,
            border: selecionada
                ? Border.all(
                    color: Theme.of(context).colorScheme.onSurface,
                    width: 3,
                  )
                : null,
          ),
          child: selecionada
              ? const Icon(Icons.check, size: 20, color: Colors.white)
              : null,
        ),
      ),
    );
  }
}
