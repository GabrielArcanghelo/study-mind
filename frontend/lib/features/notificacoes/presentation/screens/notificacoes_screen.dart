import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../../../shared/widgets/pagina_atualizavel.dart';
import '../../data/models/mensagem_push.dart';
import '../../data/models/notificacao.dart';
import '../../providers/notificacoes_provider.dart';
import '../widgets/cartao_notificacao.dart';
import '../widgets/permissao_push.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/nivel_dominio.dart';
import '../../../../shared/widgets/cabecalho_tela.dart';
import '../../../../shared/widgets/etiqueta_status.dart';

/// Lista de notificações do aluno. Ao exibi-las, marca como lidas (no
/// servidor, só os ids exibidos) e destaca as que eram novas nesta visita.
class NotificacoesScreen extends ConsumerStatefulWidget {
  const NotificacoesScreen({super.key});

  @override
  ConsumerState<NotificacoesScreen> createState() => _NotificacoesScreenState();
}

class _NotificacoesScreenState extends ConsumerState<NotificacoesScreen> {
  /// Ids que chegaram não lidos nesta visita. Fica guardado porque, logo
  /// depois de marcar, o servidor passa a devolvê-los como lidos e o
  /// destaque sumiria antes de o aluno vê-lo.
  final _novas = <int>{};

  @override
  void initState() {
    super.initState();
    ref.listenManual(listaNotificacoesProvider, (_, atual) {
      final lista = atual.value;
      if (lista != null) _aoExibir(lista);
    }, fireImmediately: true);
  }

  void _aoExibir(List<Notificacao> lista) {
    final naoLidas = lista.where((n) => !n.lida).toList();
    if (naoLidas.isEmpty) return;
    // Sem setState: a própria mudança da lista já provoca a reconstrução, e
    // este método também roda no initState, antes do primeiro build.
    _novas.addAll(naoLidas.map((n) => n.id));
    // Só o que foi exibido: uma notificação criada depois não entra aqui.
    ref.read(marcarLidasControllerProvider.notifier).marcarExibidas(naoLidas);
  }

  /// Para onde a notificação leva: a sessão ligada a ela ou, nos avisos de
  /// meta, o Início (onde fica o card de metas). `null` = não leva a nada.
  VoidCallback? _destino(BuildContext context, Notificacao notificacao) {
    final idSessao = notificacao.idSessaoEstudo;
    if (idSessao == null && !notificacao.ehDeMeta) return null;
    return () => context.go(destinoDaNotificacao(notificacao.tipo, idSessao));
  }

  Future<void> _atualizar() async {
    ref.invalidate(listaNotificacoesProvider);
    try {
      await ref.read(listaNotificacoesProvider.future);
    } on Object {
      // O erro já aparece na tela pelo estado do provider.
    }
  }

  @override
  Widget build(BuildContext context) {
    final lista = ref.watch(listaNotificacoesProvider);

    return Scaffold(
      appBar: CabecalhoTela(
        titulo: 'Notificações',
        acoes: [
          if (_novas.isNotEmpty)
            Center(
              child: EtiquetaStatus(
                texto: _novas.length == 1 ? '1 nova' : '${_novas.length} novas',
                cores: CoresEtiqueta(
                  fundo: context.coresSM.primariaSuave,
                  texto: context.coresSM.primariaTextoSuave,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AvisoPermissaoPush(),
          Expanded(
            child: lista.when(
              // Mantém a lista na tela enquanto recarrega sozinha.
              skipLoadingOnReload: true,
              loading: () => PaginaAtualizavel.centralizada(
                aoAtualizar: _atualizar,
                centralizado: const Carregando(),
              ),
              error: (erro, _) => PaginaAtualizavel.centralizada(
                aoAtualizar: _atualizar,
                centralizado: MensagemErro(
                  mensagem: ApiException.mensagemDe(erro),
                  aoTentarNovamente: _atualizar,
                ),
              ),
              data: (notificacoes) {
                if (notificacoes.isEmpty) {
                  return PaginaAtualizavel.centralizada(
                    aoAtualizar: _atualizar,
                    centralizado: const EstadoVazio(
                      icone: AppIcones.notificacoes,
                      titulo: 'Nenhuma notificação ainda',
                      mensagem:
                          'Lembretes de sessões e avisos da sua sequência '
                          'e das suas metas aparecem aqui.',
                    ),
                  );
                }
                return PaginaAtualizavel(
                  aoAtualizar: _atualizar,
                  filhos: [
                    for (final notificacao in notificacoes) ...[
                      CartaoNotificacao(
                        notificacao: notificacao,
                        nova: _novas.contains(notificacao.id),
                        aoTocar: _destino(context, notificacao),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
