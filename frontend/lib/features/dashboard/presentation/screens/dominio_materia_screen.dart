import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../../../shared/widgets/pagina_atualizavel.dart';
import '../../data/models/dominio.dart';
import '../../providers/dashboard_provider.dart';
import '../widgets/barra_percentual.dart';
import '../widgets/cartao_dominio_materia.dart';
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
      appBar: AppBar(
        title: Text(materia?.nome ?? 'Domínio da matéria'),
        actions: [
          if (materia != null)
            IconButton(
              tooltip: 'Ver histórico de sessões',
              icon: const Icon(Icons.history),
              onPressed: () => context.go(Rotas.historicoDaMateria(materia.id)),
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
                  icone: Icons.search_off,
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
    final cor = corDaMateria(context, materia);
    final estudados = materia.assuntos
        .where((assunto) => assunto.coeficiente != null)
        .toList();
    final agora = DateTime.now();

    return [
      Text('Domínio médio', style: tema.textTheme.titleMedium),
      const SizedBox(height: 8),
      BarraPercentual(
        valor: materia.coeficienteMedio,
        cor: cor,
        semValor: 'Ainda não estudada',
      ),
      const SizedBox(height: 4),
      Text(
        'Média dos ${materia.assuntosEstudados} de ${materia.totalAssuntos} '
        'assuntos já estudados. O domínio cai aos poucos se o assunto ficar '
        'sem estudo e zera em 30 dias.',
        style: tema.textTheme.bodySmall,
      ),
      const SizedBox(height: 24),
      if (materia.assuntos.isEmpty)
        const EstadoVazio(
          icone: Icons.topic_outlined,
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
          GraficoDominio(
            barras: [
              for (final assunto in estudados)
                (rotulo: assunto.nome, valor: assunto.coeficiente!, cor: cor),
            ],
          ),
          const SizedBox(height: 16),
        ],
        for (final assunto in materia.assuntos) ...[
          ItemDominioAssunto(assunto: assunto, cor: cor, agora: agora),
          const SizedBox(height: 8),
        ],
      ],
    ];
  }
}
