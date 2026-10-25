import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../shared/widgets/cartao_item.dart';
import '../../../../shared/widgets/dialogo_confirmacao.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/lista_assincrona.dart';
import '../../data/models/assunto.dart';
import '../../providers/assuntos_provider.dart';
import '../../providers/materias_provider.dart';
import '../widgets/assunto_form_dialog.dart';

/// Assuntos de uma matéria, com criar, editar e excluir.
/// Tocar num assunto abre as anotações dele.
class AssuntosScreen extends ConsumerWidget {
  const AssuntosScreen({super.key, required this.materiaId});

  final int materiaId;

  Future<void> _recarregar(WidgetRef ref) async {
    ref.invalidate(assuntosProvider(materiaId));
    try {
      await ref.read(assuntosProvider(materiaId).future);
    } on Object {
      // O erro já aparece na tela pelo estado do provider.
    }
  }

  void _abrirFormulario(BuildContext context, {Assunto? assunto}) {
    showDialog<void>(
      context: context,
      builder: (_) => AssuntoFormDialog(materiaId: materiaId, assunto: assunto),
    );
  }

  Future<void> _excluir(
    BuildContext context,
    WidgetRef ref,
    Assunto assunto,
  ) async {
    final confirmou = await confirmarAcao(
      context,
      titulo: 'Excluir assunto?',
      mensagem:
          'Excluir o assunto “${assunto.nome}”? Serão apagados as '
          'anotações, flashcards, questionários (com tentativas e respostas) '
          'e o domínio calculado dele. Sessões de estudo e conversas ligadas '
          'a este assunto serão mantidas, mas sem assunto. Esta ação não '
          'pode ser desfeita.',
      rotuloConfirmar: 'Excluir',
      destrutiva: true,
    );
    if (!confirmou) return;

    final controller = ref.read(excluirAssuntoControllerProvider.notifier);
    final excluiu = await controller.excluir(
      materiaId: materiaId,
      id: assunto.id,
    );
    if (excluiu || !context.mounted) return;

    final erro = ref.read(excluirAssuntoControllerProvider).error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          erro == null
              ? 'Não foi possível excluir o assunto.'
              : ApiException.mensagemDe(erro),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assuntos = ref.watch(assuntosProvider(materiaId));
    final excluindo = ref.watch(excluirAssuntoControllerProvider).isLoading;
    final nomeMateria = ref.watch(materiaProvider(materiaId)).value?.nome;

    return Scaffold(
      appBar: AppBar(
        title: Text(nomeMateria ?? 'Assuntos'),
        actions: [
          IconButton(
            tooltip: 'Ver histórico de sessões',
            icon: const Icon(Icons.history),
            onPressed: () => context.go(Rotas.historicoDaMateria(materiaId)),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(context),
        icon: const Icon(Icons.add),
        label: const Text('Novo assunto'),
      ),
      body: Column(
        children: [
          if (excluindo) const LinearProgressIndicator(),
          Expanded(
            child: ListaAssincrona<Assunto>(
              valor: assuntos,
              aoRecarregar: () => _recarregar(ref),
              vazio: EstadoVazio(
                icone: Icons.topic_outlined,
                titulo: 'Nenhum assunto ainda',
                mensagem:
                    'Divida a matéria em assuntos para guardar suas '
                    'anotações.',
                acao: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () => _abrirFormulario(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Criar assunto'),
                ),
              ),
              itemBuilder: (context, assunto) => CartaoItem(
                titulo: assunto.nome,
                subtitulo: assunto.descricao,
                inicio: const Icon(Icons.topic_outlined),
                aoTocar: () => context.go(Rotas.assunto(materiaId, assunto.id)),
                aoEditar: () => _abrirFormulario(context, assunto: assunto),
                aoExcluir: () => _excluir(context, ref, assunto),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
