import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../../materias/providers/materias_provider.dart';
import '../../data/models/qualidade_revisao.dart';
import '../../providers/flashcards_provider.dart';
import '../widgets/botoes_qualidade.dart';
import '../widgets/cartao_flashcard.dart';
import '../widgets/resumo_revisao.dart';

/// Revisão de flashcards (SM-2): a fila do dia inteira ou, com [assuntoId],
/// só os cards daquele assunto.
class RevisaoScreen extends ConsumerWidget {
  const RevisaoScreen({super.key, this.materiaId, this.assuntoId});

  /// Usado só para mostrar o nome do assunto no título.
  final int? materiaId;
  final int? assuntoId;

  void _voltar(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      // Ex.: a página foi recarregada no navegador e não há para onde voltar.
      context.go(Rotas.estudar);
    }
  }

  String _titulo(WidgetRef ref) {
    if (assuntoId == null) return 'Revisão do dia';
    final materia = materiaId;
    final nome = materia == null
        ? null
        : ref
              .watch(assuntosProvider(materia))
              .value
              ?.where((assunto) => assunto.id == assuntoId)
              .firstOrNull
              ?.nome;
    return nome == null ? 'Revisão do assunto' : 'Revisão: $nome';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = sessaoRevisaoProvider(assuntoId);
    final sessao = ref.watch(provider);

    return Scaffold(
      appBar: AppBar(title: Text(_titulo(ref))),
      body: sessao.when(
        loading: () => const Carregando(mensagem: 'Carregando a revisão…'),
        error: (erro, _) => MensagemErro(
          mensagem: ApiException.mensagemDe(erro),
          aoTentarNovamente: () => ref.invalidate(provider),
        ),
        data: (estado) {
          if (estado.cartoes.isEmpty) {
            return EstadoVazio(
              icone: Icons.celebration_outlined,
              titulo: 'Nada para revisar hoje 🎉',
              mensagem: assuntoId == null
                  ? 'Você está em dia com todos os flashcards.'
                  : 'Este assunto não tem flashcards pendentes. Volte amanhã!',
              acao: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(120, 48),
                ),
                onPressed: () => _voltar(context),
                child: const Text('Voltar'),
              ),
            );
          }
          if (estado.terminou) {
            return ResumoRevisao(
              revisados: estado.revisados,
              lembrados: estado.lembrados,
              aoVoltar: () => _voltar(context),
            );
          }
          final controller = ref.read(provider.notifier);
          return _SessaoEmAndamento(
            estado: estado,
            aoVirar: controller.virar,
            aoAvaliar: controller.avaliar,
          );
        },
      ),
    );
  }
}

class _SessaoEmAndamento extends StatelessWidget {
  const _SessaoEmAndamento({
    required this.estado,
    required this.aoVirar,
    required this.aoAvaliar,
  });

  final EstadoRevisao estado;
  final VoidCallback aoVirar;
  final ValueChanged<QualidadeRevisao> aoAvaliar;

  @override
  Widget build(BuildContext context) {
    final total = estado.cartoes.length;
    final erro = estado.erroEnvio;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text('${estado.indice + 1} de $total'),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: estado.indice / total),
              const SizedBox(height: 16),
              Expanded(
                child: CartaoFlashcard(
                  cartao: estado.atual!,
                  virado: estado.virado,
                  aoVirar: aoVirar,
                ),
              ),
              const SizedBox(height: 16),
              if (erro != null) ...[
                AvisoErro(mensagem: ApiException.mensagemDe(erro)),
                const SizedBox(height: 12),
              ],
              if (estado.virado)
                BotoesQualidade(
                  habilitado: !estado.enviando,
                  aoEscolher: aoAvaliar,
                )
              else
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: aoVirar,
                  icon: const Icon(Icons.flip),
                  label: const Text('Mostrar resposta'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
