import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../../../core/utils/datas.dart';
import '../../../../shared/widgets/cartao_item.dart';
import '../../../../shared/widgets/dialogo_quantidade.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/etiqueta_dificuldade.dart';
import '../../../../shared/widgets/geracao_ia.dart';
import '../../../../shared/widgets/lista_assincrona.dart';
import '../../../materias/data/models/assunto.dart';
import '../../data/models/questionario_resumo.dart';
import '../../data/questionarios_repository.dart';
import '../../providers/questionarios_provider.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/fab_estendido.dart';
import '../../../../shared/widgets/icone_em_quadrado.dart';

/// Aba "Questionários" da tela do assunto: lista e geração com IA.
/// Tocar num questionário abre a tela para respondê-lo (pode refazer).
class QuestionariosAba extends ConsumerWidget {
  const QuestionariosAba({super.key, required this.assunto});

  final AssuntoRef assunto;

  Future<void> _recarregar(WidgetRef ref) async {
    ref.invalidate(listaQuestionariosProvider(assunto));
    try {
      await ref.read(listaQuestionariosProvider(assunto).future);
    } on Object {
      // O erro já aparece na tela pelo estado do provider.
    }
  }

  void _abrir(BuildContext context, int questionarioId) => context.go(
    Rotas.questionario(assunto.materiaId, assunto.assuntoId, questionarioId),
  );

  Future<void> _gerar(BuildContext context, WidgetRef ref) async {
    final config = await pedirGeracao(
      context,
      titulo: 'Gerar questionário com IA',
      rotulo: 'Quantas questões?',
      maximo: QuestionariosRepository.quantidadeMaxima,
      comEstiloDeBanca: true,
    );
    if (config == null || !context.mounted) return;

    final controller = ref.read(gerarQuestionarioControllerProvider.notifier);
    final questionario = await gerarComIa(
      context,
      gerar: () => controller.gerar(
        assunto: assunto,
        quantidade: config.quantidade,
        dificuldade: config.dificuldade,
        estilo: config.estilo,
      ),
      erroAtual: () => ref.read(gerarQuestionarioControllerProvider).error,
    );
    if (questionario == null || !context.mounted) return;

    if (questionario.questoes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A IA não gerou questões válidas. Tente novamente.'),
        ),
      );
      return;
    }
    // Recém-gerado: vai direto para responder.
    _abrir(context, questionario.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questionarios = ref.watch(listaQuestionariosProvider(assunto));
    // Mantém o controller vivo durante a geração (ele é autoDispose).
    ref.watch(gerarQuestionarioControllerProvider);

    return Scaffold(
      floatingActionButton: FabEstendido(
        aoPressionar: () => _gerar(context, ref),
        icone: AppIcones.ia,
        rotulo: 'Gerar questionário',
        ia: true,
      ),
      body: ListaAssincrona<QuestionarioResumo>(
        valor: questionarios,
        aoRecarregar: () => _recarregar(ref),
        vazio: EstadoVazio(
          icone: AppIcones.questionario,
          tom: TomFuncao.ia,
          titulo: 'Nenhum questionário ainda',
          mensagem:
              'A IA cria questões de múltipla escolha sobre este '
              'assunto, se quiser no estilo de uma banca, com correção e '
              'explicação de cada resposta.',
          acao: BotaoPrincipal(
            ia: true,
            icone: AppIcones.ia,
            aoPressionar: () => _gerar(context, ref),
            texto: 'Gerar questionário',
          ),
        ),
        itemBuilder: (context, questionario) => CartaoItem(
          titulo: _titulo(questionario),
          subtitulo: _subtitulo(questionario),
          inicio: const IconeEmQuadrado(
            icone: AppIcones.questionario,
            tom: TomFuncao.ia,
            tamanho: 44,
          ),
          fim: EtiquetaDificuldade(dificuldade: questionario.dificuldade),
          aoTocar: () => _abrir(context, questionario.id),
        ),
      ),
    );
  }

  /// "10 questões" ou, com banca, "10 questões · estilo Cebraspe".
  String _subtitulo(QuestionarioResumo questionario) {
    final total = switch (questionario.totalQuestoes) {
      0 => 'Sem questões',
      1 => '1 questão',
      final total => '$total questões',
    };
    final banca = questionario.banca;
    return banca == null ? total : '$total · estilo $banca';
  }

  String _titulo(QuestionarioResumo questionario) {
    final criadoEm = questionario.criadoEm;
    return criadoEm == null
        ? 'Questionário ${questionario.id}'
        : 'Questionário de ${Datas.formatarDataHora(criadoEm)}';
  }
}
