import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/barra_progresso.dart';
import '../../../../shared/widgets/botao_icone.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/icone_em_quadrado.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../../../shared/widgets/pausa_ao_ocultar.dart';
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
    if (materia == null) return 'Revisão do assunto';
    final nomeMateria = ref.watch(materiaProvider(materia)).value?.nome;
    final nome = ref
        .watch(assuntosProvider(materia))
        .value
        ?.where((assunto) => assunto.id == assuntoId)
        .firstOrNull
        ?.nome;
    if (nome == null) return 'Revisão do assunto';
    return nomeMateria == null ? 'Revisão: $nome' : '$nomeMateria · $nome';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = sessaoRevisaoProvider(assuntoId);
    final sessao = ref.watch(provider);
    final estado = sessao.value;
    final emAndamento =
        estado != null && estado.cartoes.isNotEmpty && !estado.terminou;

    final tela = Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                _Topo(
                  titulo: _titulo(ref),
                  aoFechar: () => _voltar(context),
                  progresso: emAndamento
                      ? (atual: estado.indice + 1, total: estado.cartoes.length)
                      : null,
                ),
                Expanded(
                  child: sessao.when(
                    loading: () =>
                        const Carregando(mensagem: 'Carregando a revisão…'),
                    error: (erro, _) => MensagemErro(
                      mensagem: ApiException.mensagemDe(erro),
                      aoTentarNovamente: () => ref.invalidate(provider),
                    ),
                    data: (estado) {
                      if (estado.cartoes.isEmpty) {
                        return EstadoVazio(
                          icone: AppIcones.conquista,
                          tom: TomFuncao.sucesso,
                          titulo: 'Nada para revisar hoje 🎉',
                          mensagem: assuntoId == null
                              ? 'Você está em dia com todos os flashcards.'
                              : 'Este assunto não tem flashcards pendentes. '
                                    'Volte amanhã!',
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
    // App em segundo plano ou aba oculta não conta como tempo de lembrar.
    return PausaAoOcultar(
      aoOcultar: () => ref.read(provider.notifier).pausar(),
      aoMostrar: () => ref.read(provider.notifier).retomar(),
      child: tela,
    );
  }
}

/// Topo da revisão: fechar, título e o progresso "5 de 12" com a barra.
class _Topo extends StatelessWidget {
  const _Topo({
    required this.titulo,
    required this.aoFechar,
    required this.progresso,
  });

  final String titulo;
  final VoidCallback aoFechar;
  final ({int atual, int total})? progresso;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final progresso = this.progresso;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 20, 8),
      child: Row(
        children: [
          BotaoIcone(
            icone: AppIcones.fechar,
            dica: 'Fechar revisão',
            aoPressionar: aoFechar,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (progresso != null)
                      Text(
                        '${progresso.atual} de ${progresso.total}',
                        style: tema.textTheme.bodySmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
                if (progresso != null) ...[
                  const SizedBox(height: 8),
                  BarraProgresso(
                    valor: (progresso.atual - 1) / progresso.total,
                    cor: c.primaria,
                    trilho: c.abasFundo,
                  ),
                ],
              ],
            ),
          ),
        ],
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
    final erro = estado.erroEnvio;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        children: [
          Expanded(
            child: CartaoFlashcard(
              cartao: estado.atual!,
              virado: estado.virado,
              aoVirar: aoVirar,
            ),
          ),
          const SizedBox(height: 18),
          if (erro != null) ...[
            AvisoErro(mensagem: ApiException.mensagemDe(erro)),
            const SizedBox(height: 12),
          ],
          if (estado.virado)
            BotoesQualidade(habilitado: !estado.enviando, aoEscolher: aoAvaliar)
          else
            SizedBox(
              width: double.infinity,
              child: BotaoPrincipal(
                icone: AppIcones.virarCartao,
                texto: 'Mostrar resposta',
                aoPressionar: aoVirar,
              ),
            ),
        ],
      ),
    );
  }
}
