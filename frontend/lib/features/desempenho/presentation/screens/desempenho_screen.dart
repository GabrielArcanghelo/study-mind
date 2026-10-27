import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../shared/widgets/cabecalho_tela.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../../../shared/widgets/pagina_atualizavel.dart';
import '../../../materias/providers/materias_provider.dart';
import '../../data/models/filtro_desempenho.dart';
import '../../providers/desempenho_provider.dart';
import '../widgets/conteudo_desempenho.dart';
import '../widgets/filtros_desempenho.dart';

/// Desempenho × tempo de resposta (aberta pelo Início).
///
/// O [filtro] vem da URL: trocar um filtro troca a URL, e a tela é
/// reconstruída com ele. Assim os filtros sobrevivem ao F5 no navegador.
class DesempenhoScreen extends ConsumerWidget {
  const DesempenhoScreen({super.key, required this.filtro});

  final FiltroDesempenho filtro;

  void _voltar(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      // Ex.: a página foi recarregada no navegador e não há para onde voltar.
      context.go(Rotas.inicio);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = desempenhoProvider(filtro);
    final desempenho = ref.watch(provider);
    // A lista de matérias só alimenta o filtro; se falhar, o resto funciona.
    final materias = ref.watch(listaMateriasProvider).value;

    Future<void> atualizar() async {
      ref.invalidate(provider);
      try {
        await ref.read(provider.future);
      } on Object {
        // O erro já aparece na tela pelo estado do provider.
      }
    }

    return Scaffold(
      appBar: CabecalhoTela(
        titulo: 'Desempenho',
        subtitulo: 'Acerto × tempo de resposta',
        aoVoltar: () => _voltar(context),
      ),
      body: PaginaAtualizavel(
        aoAtualizar: atualizar,
        larguraMaxima: 1040,
        filhos: [
          BarraFiltrosDesempenho(
            filtro: filtro,
            materias: materias,
            aoMudar: (novo) =>
                context.go(Rotas.desempenho(novo.paraQuery())),
          ),
          const SizedBox(height: 16),
          desempenho.when(
            skipLoadingOnReload: true,
            loading: () => const SizedBox(
              height: 280,
              child: Carregando(mensagem: 'Calculando seu desempenho…'),
            ),
            error: (erro, _) => MensagemErro(
              mensagem: ApiException.mensagemDe(erro),
              aoTentarNovamente: atualizar,
            ),
            data: (dados) => ConteudoDesempenho(desempenho: dados),
          ),
        ],
      ),
    );
  }
}
