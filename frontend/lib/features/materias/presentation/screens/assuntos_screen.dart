import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/nivel_dominio.dart';
import '../../../../core/theme/paleta_materias.dart';
import '../../../../core/utils/formatadores.dart';
import '../../../../shared/widgets/barra_progresso.dart';
import '../../../../shared/widgets/botao_icone.dart';
import '../../../../shared/widgets/cabecalho_tela.dart';
import '../../../../shared/widgets/etiqueta_status.dart';
import '../../../../shared/widgets/fab_estendido.dart';
import '../../../dashboard/data/models/dominio.dart';
import '../../../dashboard/providers/dashboard_provider.dart';
import '../../../../shared/widgets/cartao_item.dart';
import '../../../../shared/widgets/dialogo_confirmacao.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/lista_assincrona.dart';
import '../../data/models/assunto.dart';
import '../../data/models/materia.dart';
import '../../providers/assuntos_provider.dart';
import '../../providers/importar_pdf_provider.dart';
import '../../providers/materias_provider.dart';
import '../widgets/assunto_form_dialog.dart';
import '../widgets/importar_pdf.dart';

/// Assuntos de uma matéria, com criar, editar, excluir e importar de um PDF.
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

  void _importarPdf(BuildContext context, WidgetRef ref) {
    final existentes = ref.read(assuntosProvider(materiaId)).value ?? const [];
    importarAssuntosDePdf(
      context,
      ref,
      materiaId: materiaId,
      nomesExistentes: [for (final assunto in existentes) assunto.nome],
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
    // Mantém o provider vivo enquanto a IA lê o PDF (ele é autoDispose).
    ref.watch(sugerirAssuntosPdfControllerProvider);
    final materia = ref.watch(materiaProvider(materiaId)).value;
    // O domínio vem do dashboard (não há rota própria). Sem ele, a tela
    // funciona igual, só sem os percentuais.
    final dominio = ref.watch(dashboardProvider).value?.materia(materiaId);

    return Scaffold(
      appBar: CabecalhoTela(
        titulo: 'Assuntos',
        acoes: [
          BotaoIcone(
            icone: AppIcones.importarPdf,
            dica: 'Importar assuntos de um PDF',
            aoPressionar: () => _importarPdf(context, ref),
          ),
          const SizedBox(width: 8),
          BotaoIcone(
            icone: AppIcones.historico,
            dica: 'Ver histórico de sessões',
            aoPressionar: () => context.go(Rotas.historicoDaMateria(materiaId)),
          ),
        ],
      ),
      floatingActionButton: FabEstendido(
        aoPressionar: () => _abrirFormulario(context),
        icone: AppIcones.adicionar,
        rotulo: 'Novo assunto',
      ),
      body: Column(
        children: [
          if (excluindo) const LinearProgressIndicator(),
          Expanded(
            child: ListaAssincrona<Assunto>(
              valor: assuntos,
              aoRecarregar: () => _recarregar(ref),
              cabecalho: [
                if (materia != null) ...[
                  _CabecalhoMateria(
                    materia: materia,
                    totalAssuntos: assuntos.value?.length ?? 0,
                    dominio: dominio,
                  ),
                  const SizedBox(height: 6),
                ],
              ],
              vazio: EstadoVazio(
                icone: AppIcones.assunto,
                titulo: 'Nenhum assunto ainda',
                mensagem:
                    'Divida a matéria em assuntos para guardar suas '
                    'anotações, ou deixe a IA sugerir a partir de um PDF.',
                acao: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: () => _abrirFormulario(context),
                      icon: const Icon(AppIcones.adicionar, size: 20),
                      label: const Text('Criar assunto'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: () => _importarPdf(context, ref),
                      icon: const Icon(AppIcones.importarPdf, size: 20),
                      label: const Text('Importar de PDF'),
                    ),
                  ],
                ),
              ),
              itemBuilder: (context, assunto) {
                final dominioAssunto = dominio?.assuntos
                    .where((item) => item.id == assunto.id)
                    .firstOrNull;
                final naoEstudado =
                    dominioAssunto != null && !dominioAssunto.estudado;
                return CartaoItem(
                  titulo: assunto.nome,
                  subtitulo:
                      assunto.descricao ??
                      (naoEstudado ? 'Ainda não estudado' : null),
                  fim: dominioAssunto == null
                      ? null
                      : _ChipDominio(valor: dominioAssunto.coeficiente),
                  aoTocar: () =>
                      context.go(Rotas.assunto(materiaId, assunto.id)),
                  aoEditar: () => _abrirFormulario(context, assunto: assunto),
                  aoExcluir: () => _excluir(context, ref, assunto),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Cartão do topo no tom claro da matéria: ícone, nome, quantidade de
/// assuntos e domínio médio com a barra.
class _CabecalhoMateria extends StatelessWidget {
  const _CabecalhoMateria({
    required this.materia,
    required this.totalAssuntos,
    required this.dominio,
  });

  final Materia materia;
  final int totalAssuntos;
  final DominioMateria? dominio;

  @override
  Widget build(BuildContext context) {
    final cores = context.coresMateria(materia.cor);
    final tema = Theme.of(context);
    final media = dominio?.coeficienteMedio;
    final quantidade = totalAssuntos == 1
        ? '1 assunto'
        : '$totalAssuntos assuntos';
    final resumo = media == null
        ? quantidade
        : '$quantidade · domínio médio ${Formatadores.percentual(media)}%';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cores.tomClaro,
        borderRadius: BorderRadius.circular(AppRaios.folha - 4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: cores.cor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  AppIcones.materia,
                  color: context.coresSM.superficie,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      materia.nome,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.headlineSmall,
                    ),
                    Text(
                      resumo,
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: cores.texto,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (media != null) ...[
            const SizedBox(height: 14),
            BarraProgresso(
              valor: media / 100,
              cor: cores.texto,
              trilho: cores.cor.withValues(alpha: 0.2),
            ),
          ],
        ],
      ),
    );
  }
}

/// Pílula com o percentual do assunto na cor do nível ("Novo" se nunca
/// estudado).
class _ChipDominio extends StatelessWidget {
  const _ChipDominio({required this.valor});

  final double? valor;

  @override
  Widget build(BuildContext context) {
    final valor = this.valor;
    final nivel = nivelDeDominio(valor);
    return EtiquetaStatus(
      texto: valor == null
          ? nivel.rotulo
          : '${Formatadores.percentual(valor)}%',
      cores: coresDoNivel(nivel, context.coresSM).chip,
    );
  }
}
