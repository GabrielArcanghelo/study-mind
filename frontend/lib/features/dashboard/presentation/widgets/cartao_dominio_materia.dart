import 'package:flutter/material.dart';

import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/nivel_dominio.dart';
import '../../../../core/theme/paleta_materias.dart';
import '../../../../core/utils/formatadores.dart';
import '../../../../shared/widgets/barra_progresso.dart';
import '../../data/models/dominio.dart';

/// Cor da matéria no dashboard (já convertida para a paleta nova).
Color corDaMateria(BuildContext context, DominioMateria materia) =>
    context.coresMateria(materia.cor).cor;

/// Inicial da matéria num quadrado no tom claro da cor dela.
class AvatarMateria extends StatelessWidget {
  const AvatarMateria({
    super.key,
    required this.nome,
    required this.cor,
    this.tamanho = 44,
  });

  final String nome;

  /// `#RRGGBB` gravado.
  final String? cor;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final cores = context.coresMateria(cor);
    final limpo = nome.trim();
    return Container(
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: cores.tomClaro,
        borderRadius: BorderRadius.circular(AppRaios.icone + 1),
      ),
      child: Text(
        limpo.isEmpty ? '?' : limpo.characters.first.toUpperCase(),
        style: TextStyle(
          fontFamily: AppFontes.titulos,
          fontWeight: FontWeight.w700,
          fontSize: tamanho * 0.4,
          color: cores.texto,
        ),
      ),
    );
  }
}

/// Matéria na lista do dashboard: nome, percentual, barra na cor do nível
/// e "Nível · X de Y assuntos".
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
    final tema = Theme.of(context);
    final c = context.coresSM;
    final valor = materia.coeficienteMedio;
    final nivel = nivelDeDominio(valor);
    final cores = coresDoNivel(nivel, c);
    final assuntos =
        '${materia.assuntosEstudados} de ${materia.totalAssuntos} '
        '${materia.totalAssuntos == 1 ? 'assunto' : 'assuntos'}';

    return Card(
      child: InkWell(
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              AvatarMateria(nome: materia.nome, cor: materia.cor),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            materia.nome,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tema.textTheme.titleMedium,
                          ),
                        ),
                        if (valor != null)
                          Text(
                            '${Formatadores.percentual(valor)}%',
                            style: TextStyle(
                              fontFamily: AppFontes.titulos,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: c.tinta,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    BarraProgresso(
                      valor: (valor ?? 0) / 100,
                      cor: cores.barra,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      valor == null
                          ? 'Ainda não estudada · $assuntos'
                          : '${nivel.rotulo} · $assuntos',
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: valor == null ? c.textoSuave : cores.chip.texto,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
