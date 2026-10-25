import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/utils/datas.dart';
import '../../../../shared/widgets/cartao_item.dart';
import '../../../../shared/widgets/dialogo_confirmacao.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/lista_assincrona.dart';
import '../../../materias/data/models/assunto.dart';
import '../../data/models/anotacao.dart';
import '../../providers/anotacoes_provider.dart';

/// Aba "Anotações" da tela do assunto, com criar, editar e excluir.
/// Tocar numa anotação abre o conteúdo dela.
class AnotacoesAba extends ConsumerWidget {
  const AnotacoesAba({super.key, required this.assunto});

  final AssuntoRef assunto;

  Future<void> _recarregar(WidgetRef ref) async {
    ref.invalidate(listaAnotacoesProvider(assunto));
    try {
      await ref.read(listaAnotacoesProvider(assunto).future);
    } on Object {
      // O erro já aparece na tela pelo estado do provider.
    }
  }

  Future<void> _excluir(
    BuildContext context,
    WidgetRef ref,
    AnotacaoResumo anotacao,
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
    final excluiu = await controller.excluir(assunto: assunto, id: anotacao.id);
    if (excluiu || !context.mounted) return;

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
    final anotacoes = ref.watch(listaAnotacoesProvider(assunto));
    final excluindo = ref.watch(excluirAnotacaoControllerProvider).isLoading;
    final (:materiaId, :assuntoId) = assunto;
    void nova() => context.go(Rotas.novaAnotacao(materiaId, assuntoId));

    // Scaffold interno: cada aba tem o próprio botão flutuante.
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-anotacoes',
        onPressed: nova,
        icon: const Icon(Icons.add),
        label: const Text('Nova anotação'),
      ),
      body: Column(
        children: [
          if (excluindo) const LinearProgressIndicator(),
          Expanded(
            child: ListaAssincrona<AnotacaoResumo>(
              valor: anotacoes,
              aoRecarregar: () => _recarregar(ref),
              vazio: EstadoVazio(
                icone: Icons.sticky_note_2_outlined,
                titulo: 'Nenhuma anotação ainda',
                mensagem: 'Escreva sua primeira anotação sobre este assunto.',
                acao: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: nova,
                  icon: const Icon(Icons.add),
                  label: const Text('Criar anotação'),
                ),
              ),
              itemBuilder: (context, anotacao) => CartaoItem(
                titulo: anotacao.titulo,
                subtitulo: _subtitulo(anotacao),
                inicio: Icon(
                  anotacao.origem == OrigemAnotacao.ia
                      ? Icons.auto_awesome_outlined
                      : Icons.sticky_note_2_outlined,
                ),
                aoTocar: () => context.go(
                  Rotas.anotacao(materiaId, assuntoId, anotacao.id),
                ),
                aoEditar: () => context.go(
                  Rotas.editarAnotacao(materiaId, assuntoId, anotacao.id),
                ),
                aoExcluir: () => _excluir(context, ref, anotacao),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _subtitulo(AnotacaoResumo anotacao) {
    final partes = [
      if (anotacao.origem == OrigemAnotacao.ia) 'Gerada por IA',
      if (anotacao.atualizadoEm != null)
        'Atualizada em ${Datas.formatarDataHora(anotacao.atualizadoEm!)}',
    ];
    return partes.isEmpty ? null : partes.join(' · ');
  }
}
