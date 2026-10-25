import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/barra_progresso.dart';
import '../../../../shared/widgets/cabecalho_tela.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/dialogo_confirmacao.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../data/models/questionario.dart';
import '../../providers/questionarios_provider.dart';
import '../widgets/cartao_questao.dart';
import '../widgets/resultado_questionario_view.dart';

/// Responder um questionário e ver a correção logo em seguida.
/// O mesmo questionário pode ser refeito quantas vezes o aluno quiser.
class ResponderQuestionarioScreen extends ConsumerWidget {
  const ResponderQuestionarioScreen({
    super.key,
    required this.questionarioId,
    this.materiaId,
    this.assuntoId,
  });

  /// `null` quando aberto pelo chat, que só conhece o id do questionário.
  final int? materiaId;
  final int? assuntoId;
  final int questionarioId;

  void _voltar(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    // Ex.: página recarregada no navegador: volta à aba de origem.
    final materia = materiaId;
    final assunto = assuntoId;
    context.go(
      materia != null && assunto != null
          ? Rotas.assuntoNaAba(materia, assunto, 'questionarios')
          : Rotas.chat,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questionario = ref.watch(questionarioProvider(questionarioId));
    final resolucao = ref.watch(resolucaoQuestionarioProvider(questionarioId));
    final controller = ref.read(
      resolucaoQuestionarioProvider(questionarioId).notifier,
    );

    return Scaffold(
      appBar: CabecalhoTela(
        titulo: resolucao.corrigido ? 'Resultado' : 'Questionário',
        subtitulo: switch (questionario.value?.questoes.length) {
          null || 0 => null,
          1 => '1 questão',
          final total => '$total questões',
        },
        aoVoltar: () => _voltar(context),
      ),
      body: questionario.when(
        loading: () => const Carregando(mensagem: 'Carregando questões…'),
        error: (erro, _) => MensagemErro(
          mensagem: ApiException.mensagemDe(erro),
          aoTentarNovamente: () =>
              ref.invalidate(questionarioProvider(questionarioId)),
        ),
        data: (questionario) {
          if (questionario.questoes.isEmpty) {
            return EstadoVazio(
              icone: AppIcones.questionario,
              titulo: 'A IA não gerou questões válidas',
              mensagem: 'Gere um novo questionário.',
              acao: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(120, 48),
                ),
                onPressed: () => _voltar(context),
                child: const Text('Voltar'),
              ),
            );
          }
          final resultado = resolucao.resultado;
          if (resultado != null) {
            return ResultadoQuestionarioView(
              questionario: questionario,
              resultado: resultado,
              escolhas: resolucao.escolhas,
              aoRefazer: controller.refazer,
              aoVoltar: () => _voltar(context),
            );
          }
          return _Respondendo(
            questionario: questionario,
            estado: resolucao,
            aoEscolher: controller.escolher,
            aoEnviar: () =>
                _enviar(context, controller, questionario, resolucao),
          );
        },
      ),
    );
  }

  Future<void> _enviar(
    BuildContext context,
    ResolucaoQuestionarioController controller,
    Questionario questionario,
    EstadoResolucao estado,
  ) async {
    final emBranco = questionario.questoes.length - estado.escolhas.length;
    if (emBranco > 0) {
      final confirmou = await confirmarAcao(
        context,
        titulo: 'Enviar com questões em branco?',
        mensagem: emBranco == 1
            ? '1 questão está em branco e contará como errada.'
            : '$emBranco questões estão em branco e contarão como erradas.',
        rotuloConfirmar: 'Enviar',
      );
      if (!confirmou) return;
    }
    await controller.enviar(questionario);
  }
}

class _Respondendo extends StatelessWidget {
  const _Respondendo({
    required this.questionario,
    required this.estado,
    required this.aoEscolher,
    required this.aoEnviar,
  });

  final Questionario questionario;
  final EstadoResolucao estado;
  final void Function(int idQuestao, String alternativa) aoEscolher;
  final VoidCallback aoEnviar;

  @override
  Widget build(BuildContext context) {
    final questoes = questionario.questoes;
    final respondidas = estado.escolhas.length;
    final erro = estado.erroEnvio;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            if (estado.enviando) const LinearProgressIndicator(),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                itemCount: questoes.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, indice) {
                  final questao = questoes[indice];
                  return CartaoQuestao(
                    numero: indice + 1,
                    questao: questao,
                    escolhida: estado.escolhas[questao.id],
                    habilitado: !estado.enviando,
                    aoEscolher: (alternativa) =>
                        aoEscolher(questao.id, alternativa),
                  );
                },
              ),
            ),
            // Barra fixa no rodapé: progresso e envio sempre visíveis.
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.coresSM.superficie,
                border: Border(top: BorderSide(color: context.coresSM.borda)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (erro != null) ...[
                        AvisoErro(mensagem: ApiException.mensagemDe(erro)),
                        const SizedBox(height: 12),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$respondidas de ${questoes.length} respondidas',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 8),
                                BarraProgresso(
                                  valor: respondidas / questoes.length,
                                  cor: context.coresSM.primaria,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(120, 52),
                            ),
                            // Sem nenhuma resposta não há o que enviar
                            // (o back-end recusa a lista vazia).
                            onPressed: respondidas == 0 || estado.enviando
                                ? null
                                : aoEnviar,
                            child: const Text('Enviar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
