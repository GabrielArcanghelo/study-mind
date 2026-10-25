import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../shared/widgets/dialogo_confirmacao.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/lista_assincrona.dart';
import '../../../perfil/presentation/widgets/botao_perfil.dart';
import '../../data/models/materia.dart';
import '../../providers/materias_provider.dart';
import '../widgets/cartao_materia.dart';
import '../widgets/materia_form_dialog.dart';

/// Aba Estudar: lista de matérias com criar, editar e excluir.
/// Tocar numa matéria abre os assuntos dela.
class EstudarScreen extends ConsumerWidget {
  const EstudarScreen({super.key});

  Future<void> _recarregar(WidgetRef ref) async {
    ref.invalidate(listaMateriasProvider);
    try {
      await ref.read(listaMateriasProvider.future);
    } on Object {
      // O erro já aparece na tela pelo estado do provider.
    }
  }

  void _abrirFormulario(BuildContext context, {Materia? materia}) {
    showDialog<void>(
      context: context,
      builder: (_) => MateriaFormDialog(materia: materia),
    );
  }

  Future<void> _excluir(
    BuildContext context,
    WidgetRef ref,
    Materia materia,
  ) async {
    final confirmou = await confirmarAcao(
      context,
      titulo: 'Excluir matéria?',
      mensagem:
          'Excluir a matéria “${materia.nome}”? Serão apagados todos os '
          'seus assuntos e, neles, as anotações, flashcards, questionários '
          '(com tentativas e respostas) e o domínio calculado. Sessões de '
          'estudo e conversas ligadas a esses assuntos serão mantidas, mas '
          'sem assunto. Esta ação não pode ser desfeita.',
      rotuloConfirmar: 'Excluir',
      destrutiva: true,
    );
    if (!confirmou) return;

    final controller = ref.read(excluirMateriaControllerProvider.notifier);
    final excluiu = await controller.excluir(materia.id);
    if (excluiu || !context.mounted) return;

    final erro = ref.read(excluirMateriaControllerProvider).error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          erro == null
              ? 'Não foi possível excluir a matéria.'
              : ApiException.mensagemDe(erro),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materias = ref.watch(listaMateriasProvider);
    final excluindo = ref.watch(excluirMateriaControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Estudar'),
        actions: [
          IconButton(
            tooltip: 'Revisão do dia',
            onPressed: () => context.push(Rotas.revisao()),
            icon: const Icon(Icons.style_outlined),
          ),
          const BotaoPerfil(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(context),
        icon: const Icon(Icons.add),
        label: const Text('Nova matéria'),
      ),
      body: Column(
        children: [
          if (excluindo) const LinearProgressIndicator(),
          Expanded(
            child: ListaAssincrona<Materia>(
              valor: materias,
              aoRecarregar: () => _recarregar(ref),
              vazio: EstadoVazio(
                icone: Icons.school_outlined,
                titulo: 'Nenhuma matéria ainda',
                mensagem:
                    'Crie sua primeira matéria para organizar assuntos e '
                    'anotações.',
                acao: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () => _abrirFormulario(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Criar matéria'),
                ),
              ),
              itemBuilder: (context, materia) => CartaoMateria(
                materia: materia,
                aoTocar: () => context.go(Rotas.materia(materia.id)),
                aoEditar: () => _abrirFormulario(context, materia: materia),
                aoExcluir: () => _excluir(context, ref, materia),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
