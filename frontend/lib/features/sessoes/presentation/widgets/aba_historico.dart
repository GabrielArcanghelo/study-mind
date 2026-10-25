import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/utils/datas.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../../../shared/widgets/pagina_atualizavel.dart';
import '../../data/models/filtro_historico.dart';
import '../../data/regras_sessao.dart';
import '../../providers/historico_provider.dart';
import '../../providers/sessoes_provider.dart';
import 'barra_filtros_historico.dart';
import 'cartao_historico.dart';
import 'folha_filtros_historico.dart';
import 'resumo_historico.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../shared/widgets/icone_em_quadrado.dart';

/// Aba "Histórico" da Agenda (US07): sessões passadas, com filtros que
/// ficam na URL, resumo do filtro e paginação por "Carregar mais".
class AbaHistorico extends ConsumerWidget {
  const AbaHistorico({super.key, required this.filtro});

  final FiltroHistorico filtro;

  /// Filtros vão para a URL; o provider é recriado a partir dela.
  void _mudar(BuildContext context, FiltroHistorico novo) =>
      context.go(Rotas.historico(novo.paraQuery()));

  Future<void> _atualizar(WidgetRef ref) async {
    ref
      ..invalidate(historicoProvider(filtro))
      ..invalidate(catalogoAssuntosProvider);
    try {
      await ref.read(historicoProvider(filtro).future);
    } on Object {
      // O erro já aparece na tela pelo estado do provider.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historico = ref.watch(historicoProvider(filtro));
    // Só serve para o filtro de matéria e para mostrar a matéria de cada sessão.
    final catalogo = ref.watch(catalogoAssuntosProvider).value;
    final agora = DateTime.now();
    final hoje = DataCalendario.hojeDoAluno(agora);

    final resultado = historico.when(
      skipLoadingOnReload: true,
      loading: () => const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Carregando(),
        ),
      ],
      error: (erro, _) => [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: MensagemErro(
            mensagem: ApiException.mensagemDe(erro),
            aoTentarNovamente: () => _atualizar(ref),
          ),
        ),
      ],
      data: (estado) => estado.itens.isEmpty
          ? [_vazio(context)]
          : _lista(context, ref, estado, catalogo, agora, hoje),
    );

    // Navegador: filtros numa coluna fixa à esquerda, lista à direita.
    if (MediaQuery.sizeOf(context).width >= larguraComPainel) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 340,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 0, 28),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: FolhaFiltrosHistorico(
                    emPainel: true,
                    filtro: filtro,
                    catalogo: catalogo,
                    hoje: hoje,
                    aoMudar: (novo) => _mudar(context, novo),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: PaginaAtualizavel(
              aoAtualizar: () => _atualizar(ref),
              filhos: resultado,
            ),
          ),
        ],
      );
    }

    return PaginaAtualizavel(
      aoAtualizar: () => _atualizar(ref),
      filhos: [
        BarraFiltrosHistorico(
          filtro: filtro,
          catalogo: catalogo,
          hoje: hoje,
          aoMudar: (novo) => _mudar(context, novo),
        ),
        const SizedBox(height: 14),
        ...resultado,
      ],
    );
  }

  /// A partir desta largura de janela, os filtros ficam numa coluna fixa.
  static const larguraComPainel = 1100.0;

  Widget _vazio(BuildContext context) {
    if (!filtro.temFiltrosAtivos) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: EstadoVazio(
          icone: AppIcones.historico,
          titulo: 'Nenhuma sessão nos últimos 30 dias',
          mensagem:
              'As sessões concluídas, canceladas ou perdidas aparecem '
              'aqui.',
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: EstadoVazio(
        icone: AppIcones.buscaVazia,
        tom: TomFuncao.neutro,
        titulo: 'Nenhuma sessão encontrada com esses filtros',
        acao: OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: () => _mudar(context, const FiltroHistorico()),
          child: const Text('Limpar filtros'),
        ),
      ),
    );
  }

  List<Widget> _lista(
    BuildContext context,
    WidgetRef ref,
    EstadoHistorico estado,
    CatalogoAssuntos? catalogo,
    DateTime agora,
    DataCalendario hoje,
  ) {
    final tema = Theme.of(context);

    return [
      ResumoHistorico(total: estado.total, tempoEstudado: estado.tempoTotal),
      for (final grupo in agruparHistorico(estado.itens)) ...[
        Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 10),
          child: Text(
            _tituloDoDia(grupo.dia, hoje).toUpperCase(),
            style: tema.textTheme.labelSmall,
          ),
        ),
        for (final sessao in grupo.sessoes)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: CartaoHistorico(
              sessao: sessao,
              assunto: catalogo?.assunto(sessao.idAssunto),
              agora: agora,
              aoTocar: () => context.go(Rotas.sessao(sessao.id)),
            ),
          ),
      ],
      if (estado.temMais) _carregarMais(ref, estado),
      const SizedBox(height: 24),
    ];
  }

  /// "Hoje", "Ontem" ou "qua., 14/10" (com o ano, se não for o atual).
  static String _tituloDoDia(DataCalendario dia, DataCalendario hoje) {
    final rotulo = rotuloDoDia(dia, hoje);
    if (dia.ano == hoje.ano || rotulo == 'Hoje' || rotulo == 'Ontem') {
      return rotulo;
    }
    return '$rotulo/${dia.ano}';
  }

  Widget _carregarMais(WidgetRef ref, EstadoHistorico estado) {
    final controller = ref.read(historicoProvider(filtro).notifier);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          if (estado.erroAoCarregarMais != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                ApiException.mensagemDe(estado.erroAoCarregarMais!),
                textAlign: TextAlign.center,
              ),
            ),
          if (estado.carregandoMais)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: controller.carregarMais,
              icon: Icon(
                estado.erroAoCarregarMais != null
                    ? AppIcones.atualizar
                    : AppIcones.expandir,
                size: 18,
              ),
              label: Text(
                estado.erroAoCarregarMais != null
                    ? 'Tentar novamente'
                    : 'Carregar mais',
              ),
            ),
        ],
      ),
    );
  }
}
