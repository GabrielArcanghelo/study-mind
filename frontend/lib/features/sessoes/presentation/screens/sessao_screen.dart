import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_tema.dart';
import '../../../../shared/widgets/cabecalho_tela.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../data/models/sessao.dart';
import '../../data/regras_sessao.dart';
import '../../providers/acoes_sessao_provider.dart';
import '../../providers/sessoes_provider.dart';
import '../widgets/acoes_sessao.dart';
import '../widgets/cabecalho_sessao.dart';
import '../widgets/com_relogio.dart';
import '../widgets/escolha_teto.dart';
import '../widgets/etiqueta_situacao.dart';
import '../widgets/relogio_sessao.dart';

/// Detalhe de uma sessão com o timer e as ações (iniciar, concluir, cancelar).
///
/// O tempo restante vem sempre de `iniciada_em` (API) + relógio atual. Ao
/// recarregar a página, a URL `/agenda/sessoes/<id>` busca a sessão de novo
/// e o timer continua de onde estava.
class SessaoScreen extends ConsumerStatefulWidget {
  const SessaoScreen({super.key, required this.sessaoId});

  final int sessaoId;

  @override
  ConsumerState<SessaoScreen> createState() => _SessaoScreenState();
}

class _SessaoScreenState extends ConsumerState<SessaoScreen> {
  late final AppLifecycleListener _ciclo;

  /// Preenchido quando o iniciar falha porque outra sessão está em andamento.
  int? _idOutraEmAndamento;

  @override
  void initState() {
    super.initState();
    // Ao voltar para o app, o status pode ter mudado enquanto ele estava em
    // segundo plano (o job marcou como perdida, outro aparelho concluiu...).
    _ciclo = AppLifecycleListener(onResume: _recarregar);
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  void _recarregar() => ref.invalidate(sessaoProvider(widget.sessaoId));

  void _avisar(String mensagem) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _iniciar(Sessao sessao) async {
    setState(() => _idOutraEmAndamento = null);
    final controller = ref.read(acoesSessaoControllerProvider.notifier);
    if (await controller.iniciar(sessao.id)) return;

    final erro = ref.read(acoesSessaoControllerProvider).error;
    if (erro is! ApiException || erro.statusCode != 409) return;
    // O 409 também acontece se esta sessão não está mais pendente; só
    // oferecemos o atalho se de fato houver outra em andamento.
    try {
      final agenda = await ref.read(agendaProvider.future);
      final outra = agenda
          .where(
            (s) => s.status == StatusSessao.emAndamento && s.id != sessao.id,
          )
          .firstOrNull;
      if (mounted) setState(() => _idOutraEmAndamento = outra?.id);
    } on Object {
      // Sem a agenda, fica só a mensagem de erro.
    }
  }

  Future<void> _concluir(Sessao sessao) async {
    final controller = ref.read(acoesSessaoControllerProvider.notifier);
    if (await controller.concluir(sessao.id) && mounted) {
      _avisar('Sessão concluída! Ela conta para a sua sequência de estudos.');
    }
  }

  Future<void> _cancelar(Sessao sessao) async {
    final controller = ref.read(acoesSessaoControllerProvider.notifier);
    if (await controller.cancelar(sessao.id) && mounted) {
      _avisar(sessao.imediata ? 'Sessão descartada.' : 'Sessão cancelada.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessao = ref.watch(sessaoProvider(widget.sessaoId));
    final catalogo = ref.watch(catalogoAssuntosProvider).value;
    final acao = ref.watch(acoesSessaoControllerProvider);
    // Sessão em andamento (e limite atingido) é sempre no modo foco escuro,
    // mesmo com o app no tema claro: menos distração durante o estudo.
    final foco = sessao.value?.status == StatusSessao.emAndamento;

    final tela = Scaffold(
      appBar: CabecalhoTela(
        titulo: foco ? null : 'Sessão',
        acoes: const [],
        aoVoltar: () => _voltar(context),
      ),
      body: sessao.when(
        skipLoadingOnReload: true,
        loading: () => const Carregando(),
        error: (erro, _) => MensagemErro(
          mensagem: ApiException.mensagemDe(erro),
          aoTentarNovamente: _recarregar,
        ),
        data: (sessao) => ComRelogio(
          builder: (context, agora) => _conteudo(
            context,
            sessao,
            catalogo?.assunto(sessao.idAssunto),
            acao,
            agora,
          ),
        ),
      ),
    );
    return foco ? Theme(data: AppTema.escuro, child: tela) : tela;
  }

  void _voltar(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Rotas.agenda);
    }
  }

  Widget _conteudo(
    BuildContext context,
    Sessao sessao,
    AssuntoDoCatalogo? assunto,
    AsyncValue<void> acao,
    DateTime agora,
  ) {
    final situacao = situacaoDe(sessao, agora);
    final idOutra = _idOutraEmAndamento;
    final foco = sessao.status == StatusSessao.emAndamento;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (foco) ...[
                Center(child: _SeloFoco(situacao: situacao)),
                const SizedBox(height: 18),
                CabecalhoFoco(sessao: sessao, assunto: assunto),
                const SizedBox(height: 28),
                Center(
                  child: RelogioSessao(sessao: sessao, agora: agora),
                ),
                const SizedBox(height: 28),
              ] else ...[
                CabecalhoSessao(
                  sessao: sessao,
                  assunto: assunto,
                  situacao: situacao,
                ),
                const SizedBox(height: 14),
              ],
              AvisoDaSituacao(sessao: sessao, situacao: situacao),
              if (pertoDoTeto(sessao, agora)) ...[
                const SizedBox(height: 12),
                AvisoPertoDoTeto(sessao: sessao, agora: agora),
              ],
              if (acao.hasError) ...[
                const SizedBox(height: 12),
                AvisoErro(mensagem: ApiException.mensagemDe(acao.error!)),
                if (idOutra != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () => context.go(Rotas.sessao(idOutra)),
                    icon: const Icon(AppIcones.timer, size: 18),
                    label: const Text('Ver sessão em andamento'),
                  ),
                ],
              ],
              const SizedBox(height: 24),
              if (situacao == SituacaoSessao.limiteAtingido)
                EscolhaTeto(
                  sessao: sessao,
                  agora: agora,
                  carregando: acao.isLoading,
                  aoConcluir: () => _concluir(sessao),
                  aoDescartar: () => _cancelar(sessao),
                )
              else
                BotoesSessao(
                  sessao: sessao,
                  agora: agora,
                  carregando: acao.isLoading,
                  aoIniciar: () => _iniciar(sessao),
                  aoConcluir: () => _concluir(sessao),
                  aoCancelar: () => _cancelar(sessao),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "MODO FOCO" no topo, ou a etiqueta da situação quando ela pede atenção
/// (ex.: "Limite atingido", "Tempo esgotado").
class _SeloFoco extends StatelessWidget {
  const _SeloFoco({required this.situacao});

  final SituacaoSessao situacao;

  @override
  Widget build(BuildContext context) {
    if (situacao != SituacaoSessao.emAndamento) {
      return EtiquetaSituacao(situacao: situacao);
    }
    return Text('MODO FOCO', style: Theme.of(context).textTheme.labelSmall);
  }
}
