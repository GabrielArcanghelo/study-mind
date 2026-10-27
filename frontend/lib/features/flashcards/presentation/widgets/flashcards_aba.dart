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
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/fab_estendido.dart';
import '../../../../shared/widgets/icone_em_quadrado.dart';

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
    final config = await pedirGeracao(
      context,
      titulo: 'Gerar flashcards com IA',
      rotulo: 'Quantos flashcards?',
      maximo: FlashcardsRepository.quantidadeMaxima,
    );
    if (config == null) return;

    if (!context.mounted) return;
    final controller = ref.read(gerarFlashcardsControllerProvider.notifier);
    final criados = await gerarComIa(
      context,
      gerar: () => controller.gerar(
        assunto: assunto,
        quantidade: config.quantidade,
        dificuldade: config.dificuldade,
      ),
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
      floatingActionButton: FabEstendido(
        aoPressionar: () => _gerar(context, ref),
        icone: AppIcones.ia,
        rotulo: 'Gerar flashcards',
        ia: true,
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
                icone: AppIcones.flashcards,
                tom: TomFuncao.ia,
                titulo: 'Nenhum flashcard ainda',
                mensagem:
                    'A IA cria flashcards sobre este assunto para você '
                    'revisar com repetição espaçada.',
                acao: BotaoPrincipal(
                  ia: true,
                  icone: AppIcones.ia,
                  aoPressionar: () => _gerar(context, ref),
                  texto: 'Gerar flashcards',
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

/// Cartão azul de destaque no topo da lista: "N flashcards para revisar
/// hoje" + botão branco "Revisar (N)".
class _AvisoPendentes extends StatelessWidget {
  const _AvisoPendentes({required this.pendentes, required this.aoRevisar});

  final int pendentes;
  final VoidCallback aoRevisar;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final tema = Theme.of(context);
    final texto = pendentes == 1
        ? '1 flashcard para revisar hoje'
        : '$pendentes flashcards para revisar hoje';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
            decoration: BoxDecoration(
              color: c.primaria,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    texto,
                    style: tema.textTheme.titleLarge?.copyWith(
                      color: c.noPrimaria,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    backgroundColor: c.noPrimaria,
                    foregroundColor: c.primariaTextoSuave,
                  ),
                  onPressed: aoRevisar,
                  child: Text('Revisar ($pendentes)'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
