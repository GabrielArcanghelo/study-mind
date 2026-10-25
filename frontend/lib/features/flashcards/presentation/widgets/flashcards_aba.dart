import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../../../core/utils/datas.dart';
import '../../../../shared/widgets/dialogo_quantidade.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/geracao_ia.dart';
import '../../../../shared/widgets/lista_assincrona.dart';
import '../../../materias/data/models/assunto.dart';
import '../../data/flashcards_repository.dart';
import '../../data/models/flashcard.dart';
import '../../providers/flashcards_provider.dart';
import 'item_flashcard.dart';

/// Aba "Flashcards" da tela do assunto: lista, geração com IA e atalho
/// para revisar os cards pendentes deste assunto.
class FlashcardsAba extends ConsumerWidget {
  const FlashcardsAba({super.key, required this.assunto});

  final AssuntoRef assunto;

  Future<void> _recarregar(WidgetRef ref) async {
    ref.invalidate(listaFlashcardsProvider(assunto));
    try {
      await ref.read(listaFlashcardsProvider(assunto).future);
    } on Object {
      // O erro já aparece na tela pelo estado do provider.
    }
  }

  Future<void> _gerar(BuildContext context, WidgetRef ref) async {
    final quantidade = await pedirQuantidade(
      context,
      titulo: 'Gerar flashcards com IA',
      rotulo: 'Quantos flashcards?',
      maximo: FlashcardsRepository.quantidadeMaxima,
    );
    if (quantidade == null) return;

    if (!context.mounted) return;
    final controller = ref.read(gerarFlashcardsControllerProvider.notifier);
    final criados = await gerarComIa(
      context,
      gerar: () => controller.gerar(assunto: assunto, quantidade: quantidade),
      erroAtual: () => ref.read(gerarFlashcardsControllerProvider).error,
    );
    if (criados != null && context.mounted) {
      _avisar(context, _mensagemDeSucesso(criados));
    }
  }

  String _mensagemDeSucesso(int criados) => switch (criados) {
    0 => 'A IA não gerou flashcards válidos. Tente novamente.',
    1 => '1 flashcard criado.',
    _ => '$criados flashcards criados.',
  };

  void _avisar(BuildContext context, String mensagem) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _revisar(BuildContext context, WidgetRef ref) async {
    await context.push(
      Rotas.revisao(materiaId: assunto.materiaId, assuntoId: assunto.assuntoId),
    );
    // A revisão muda a próxima data dos cards: recarrega ao voltar.
    if (context.mounted) ref.invalidate(listaFlashcardsProvider(assunto));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flashcards = ref.watch(listaFlashcardsProvider(assunto));
    // Mantém o controller vivo durante a geração (ele é autoDispose).
    ref.watch(gerarFlashcardsControllerProvider);

    final hoje = DataCalendario.hojeDoAluno();
    final pendentes =
        flashcards.value?.where((card) => card.pendenteEm(hoje)).length ?? 0;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-flashcards',
        onPressed: () => _gerar(context, ref),
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Gerar flashcards'),
      ),
      body: Column(
        children: [
          if (pendentes > 0)
            _AvisoPendentes(
              pendentes: pendentes,
              aoRevisar: () => _revisar(context, ref),
            ),
          Expanded(
            child: ListaAssincrona<Flashcard>(
              valor: flashcards,
              aoRecarregar: () => _recarregar(ref),
              vazio: EstadoVazio(
                icone: Icons.style_outlined,
                titulo: 'Nenhum flashcard ainda',
                mensagem:
                    'A IA cria flashcards sobre este assunto para você '
                    'revisar com repetição espaçada.',
                acao: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () => _gerar(context, ref),
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Gerar flashcards'),
                ),
              ),
              itemBuilder: (context, flashcard) =>
                  ItemFlashcard(flashcard: flashcard, hoje: hoje),
            ),
          ),
        ],
      ),
    );
  }
}

/// Faixa no topo da lista: "N para revisar hoje" + botão "Revisar".
class _AvisoPendentes extends StatelessWidget {
  const _AvisoPendentes({required this.pendentes, required this.aoRevisar});

  final int pendentes;
  final VoidCallback aoRevisar;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final texto = pendentes == 1
        ? '1 flashcard para revisar hoje'
        : '$pendentes flashcards para revisar hoje';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Card(
            margin: EdgeInsets.zero,
            color: cores.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.notifications_active_outlined,
                    color: cores.onPrimaryContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      texto,
                      style: TextStyle(color: cores.onPrimaryContainer),
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: aoRevisar,
                    child: Text('Revisar ($pendentes)'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
