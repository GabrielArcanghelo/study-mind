import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/utils/datas.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/dialogo_confirmacao.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../data/models/anotacao.dart';
import '../../providers/anotacoes_provider.dart';

/// Conteúdo de uma anotação, com ações de editar e excluir.
class AnotacaoDetalheScreen extends ConsumerWidget {
  const AnotacaoDetalheScreen({
    super.key,
    required this.materiaId,
    required this.assuntoId,
    required this.anotacaoId,
  });

  final int materiaId;
  final int assuntoId;
  final int anotacaoId;

  Future<void> _excluir(
    BuildContext context,
    WidgetRef ref,
    Anotacao anotacao,
  ) async {
    final confirmou = await confirmarAcao(
      context,
      titulo: 'Excluir anotação?',
      mensagem:
          'Excluir a anotação “${anotacao.titulo}”? '
          'Esta ação não pode ser desfeita.',
      rotuloConfirmar: 'Excluir',
      destrutiva: true,
    );
    if (!confirmou) return;

    final controller = ref.read(excluirAnotacaoControllerProvider.notifier);
    final excluiu = await controller.excluir(
      assunto: (materiaId: materiaId, assuntoId: assuntoId),
      id: anotacaoId,
    );
    if (!context.mounted) return;

    if (excluiu) {
      context.go(Rotas.assunto(materiaId, assuntoId));
      return;
    }
    final erro = ref.read(excluirAnotacaoControllerProvider).error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          erro == null
              ? 'Não foi possível excluir a anotação.'
              : ApiException.mensagemDe(erro),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final anotacao = ref.watch(anotacaoProvider(anotacaoId));
    final excluindo = ref.watch(excluirAnotacaoControllerProvider).isLoading;
    final dados = anotacao.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Anotação'),
        actions: [
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: dados == null || excluindo
                ? null
                : () => context.go(
                    Rotas.editarAnotacao(materiaId, assuntoId, anotacaoId),
                  ),
          ),
          IconButton(
            tooltip: 'Excluir',
            icon: const Icon(Icons.delete_outline),
            onPressed: dados == null || excluindo
                ? null
                : () => _excluir(context, ref, dados),
          ),
        ],
      ),
      body: anotacao.when(
        skipLoadingOnReload: true,
        loading: () => const Carregando(),
        error: (erro, _) => MensagemErro(
          mensagem: ApiException.mensagemDe(erro),
          aoTentarNovamente: () => ref.invalidate(anotacaoProvider(anotacaoId)),
        ),
        data: (anotacao) => _Conteudo(anotacao: anotacao),
      ),
    );
  }
}

class _Conteudo extends StatelessWidget {
  const _Conteudo({required this.anotacao});

  final Anotacao anotacao;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final atualizadoEm = anotacao.atualizadoEm;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(
                anotacao.titulo,
                style: tema.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (anotacao.geradaPorIa)
                    const Chip(
                      avatar: Icon(Icons.auto_awesome_outlined, size: 18),
                      label: Text('Gerada por IA'),
                    ),
                  if (atualizadoEm != null)
                    Text(
                      'Atualizada em ${Datas.formatarDataHora(atualizadoEm)}',
                      style: tema.textTheme.bodySmall,
                    ),
                ],
              ),
              const Divider(height: 32),
              SelectableText(
                anotacao.conteudo,
                style: tema.textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
