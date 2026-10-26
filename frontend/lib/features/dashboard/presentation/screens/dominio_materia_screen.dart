import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/nivel_dominio.dart';
import '../../../../core/theme/paleta_materias.dart';
import '../../../../core/utils/formatadores.dart';
import '../../../../shared/widgets/anel_progresso.dart';
import '../../../../shared/widgets/botao_icone.dart';
import '../../../../shared/widgets/cabecalho_tela.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../../../shared/widgets/pagina_atualizavel.dart';
import '../../data/models/dominio.dart';
import '../../providers/dashboard_provider.dart';
import '../widgets/grafico_dominio.dart';
import '../widgets/item_dominio_assunto.dart';

/// Detalhamento do domínio de uma matéria, assunto por assunto.
///
/// Usa os mesmos dados do dashboard (não há rota própria no back-end). Após
/// recarregar a página no navegador, o dashboard é buscado de novo.
class DominioMateriaScreen extends ConsumerWidget {
  const DominioMateriaScreen({super.key, required this.materiaId});

  final int materiaId;

  Future<void> _atualizar(WidgetRef ref) async {
    ref.invalidate(dashboardProvider);
    try {
      await ref.read(dashboardProvider.future);
    } on Object {
      // O erro já aparece na tela pelo estado do provider.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardProvider);
    final materia = dashboard.value?.materia(materiaId);
    Future<void> atualizar() => _atualizar(ref);

    return Scaffold(
      appBar: CabecalhoTela(
        titulo: 'Domínio da matéria',
        acoes: [
          if (materia != null)
            BotaoIcone(
              icone: AppIcones.historico,
              dica: 'Ver histórico de sessões',
              aoPressionar: () =>
                  context.go(Rotas.historicoDaMateria(materia.id)),
            ),
        ],
      ),
      body: dashboard.when(
        skipLoadingOnReload: true,
        loading: () => PaginaAtualizavel.centralizada(
          aoAtualizar: atualizar,
          centralizado: const Carregando(),
        ),
        error: (erro, _) => PaginaAtualizavel.centralizada(
          aoAtualizar: atualizar,
          centralizado: MensagemErro(
            mensagem: ApiException.mensagemDe(erro),
            aoTentarNovamente: atualizar,
          ),
        ),
        data: (_) => materia == null
            ? PaginaAtualizavel.centralizada(
                aoAtualizar: atualizar,
                centralizado: const EstadoVazio(
                  icone: AppIcones.buscaVazia,
                  titulo: 'Matéria não encontrada',
                  mensagem: 'Ela pode ter sido excluída.',
                ),
              )
            : PaginaAtualizavel(
                aoAtualizar: atualizar,
                filhos: _conteudo(context, materia),
              ),
      ),
    );
  }

  List<Widget> _conteudo(BuildContext context, DominioMateria materia) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final estudados = materia.assuntos
        .where((assunto) => assunto.coeficiente != null)
        .toList();
    final agora = DateTime.now();

    return [
      _ResumoDominio(materia: materia),
      const SizedBox(height: 28),
      if (materia.assuntos.isEmpty)
        const EstadoVazio(
          icone: AppIcones.assunto,
          titulo: 'Nenhum assunto nesta matéria',
          mensagem: 'Crie assuntos na aba Estudar.',
        )
      else ...[
        Text('Por assunto', style: tema.textTheme.titleLarge),
        Text(
          'Começando pelo que mais precisa de estudo.',
          style: tema.textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        if (estudados.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 14, 26, 8),
              child: GraficoDominio(
                barras: [
                  for (final assunto in estudados)
                    (
                      rotulo: assunto.nome,
                      valor: assunto.coeficiente!,
                      cor: coresDoNivel(
                        nivelDeDominio(assunto.coeficiente),
                        c,
                      ).barra,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        for (final assunto in materia.assuntos) ...[
          ItemDominioAssunto(assunto: assunto, agora: agora),
          const SizedBox(height: 10),
        ],
      ],
    ];
  }
}

/// Cartão do topo: anel com o domínio médio na cor do nível, o nome da
/// matéria (na cor dela) e a explicação do cálculo.
class _ResumoDominio extends StatelessWidget {
  const _ResumoDominio({required this.materia});

  final DominioMateria materia;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final valor = materia.coeficienteMedio;
    final niveis = coresDoNivel(nivelDeDominio(valor), c);
    final trilho = valor == null ? c.trilho : niveis.chip.fundo;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: c.borda),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            AnelProgresso(
              valor: (valor ?? 0) / 100,
              cor: niveis.barra,
              trilho: trilho,
              tamanho: 96,
              espessura: 12,
              centro: TextoDoAnel(
                valor == null ? '—' : '${Formatadores.percentual(valor)}%',
                tamanho: 22,
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    materia.nome.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tema.textTheme.labelSmall?.copyWith(
                      color: context.coresMateria(materia.cor).texto,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text('Domínio médio', style: tema.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    '${valor == null ? 'Ainda não estudada. ' : ''}'
                    'Média dos ${materia.assuntosEstudados} de '
                    '${materia.totalAssuntos} assuntos já estudados. '
                    'O domínio cai aos poucos se o assunto ficar '
                    'sem estudo e zera em 30 dias.',
                    style: tema.textTheme.bodySmall?.copyWith(color: c.texto2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
