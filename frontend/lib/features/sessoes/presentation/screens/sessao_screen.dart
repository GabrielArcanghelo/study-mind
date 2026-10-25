import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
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

    return Scaffold(
      appBar: AppBar(title: const Text('Sessão de estudo')),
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CabecalhoSessao(
                sessao: sessao,
                assunto: assunto,
                situacao: situacao,
              ),
              const SizedBox(height: 24),
              if (sessao.status == StatusSessao.emAndamento) ...[
                Center(
                  child: RelogioSessao(sessao: sessao, agora: agora),
                ),
                const SizedBox(height: 24),
              ],
              AvisoDaSituacao(sessao: sessao, situacao: situacao),
              if (pertoDoTeto(sessao, agora)) ...[
                const SizedBox(height: 16),
                AvisoPertoDoTeto(sessao: sessao, agora: agora),
              ],
              if (acao.hasError) ...[
                const SizedBox(height: 16),
                AvisoErro(mensagem: ApiException.mensagemDe(acao.error!)),
                if (idOutra != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () => context.go(Rotas.sessao(idOutra)),
                    icon: const Icon(Icons.timer_outlined),
                    label: const Text('Ver sessão em andamento'),
                  ),
                ],
              ],
              const SizedBox(height: 16),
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
