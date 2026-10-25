import 'package:flutter/material.dart';

import '../../../materias/presentation/widgets/seletor_cor.dart';
import '../../data/models/dominio.dart';
import 'barra_percentual.dart';

/// Cor da matéria no dashboard (a escolhida pelo aluno, ou a do tema).
Color corDaMateria(BuildContext context, DominioMateria materia) =>
    corDeHex(materia.cor) ?? Theme.of(context).colorScheme.primary;

/// Matéria na lista do dashboard: nome, assuntos estudados e domínio médio.
class CartaoDominioMateria extends StatelessWidget {
  const CartaoDominioMateria({
    super.key,
    required this.materia,
    required this.aoTocar,
  });

  final DominioMateria materia;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cor = corDaMateria(context, materia);
    final nome = materia.nome.trim();
    final textoSobreCor =
        ThemeData.estimateBrightnessForColor(cor) == Brightness.dark
        ? Colors.white
        : Colors.black87;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: cor,
                foregroundColor: textoSobreCor,
                child: Text(nome.isEmpty ? '?' : nome[0].toUpperCase()),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      materia.nome,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${materia.assuntosEstudados} de ${materia.totalAssuntos} '
                      '${materia.totalAssuntos == 1 ? 'assunto estudado' : 'assuntos estudados'}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    BarraPercentual(
                      valor: materia.coeficienteMedio,
                      cor: cor,
                      semValor: 'Ainda não estudada',
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
