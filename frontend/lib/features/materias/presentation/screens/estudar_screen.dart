import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/cabecalho_tela.dart';
import '../../../../shared/widgets/fab_estendido.dart';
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

    final total = materias.value?.length;

    return Scaffold(
      floatingActionButton: FabEstendido(
        aoPressionar: () => _abrirFormulario(context),
        icone: AppIcones.adicionar,
        rotulo: 'Nova matéria',
      ),
      body: SafeArea(
        child: Column(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: TituloAba(
                  titulo: 'Estudar',
                  acoes: [
                    if (total != null && total > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          total == 1 ? '1 matéria' : '$total matérias',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: context.coresSM.textoSuave),
                        ),
                      ),
                    if (MediaQuery.sizeOf(context).width < 600)
                      const BotaoPerfil(),
                  ],
                ),
              ),
            ),
            if (excluindo) const LinearProgressIndicator(),
            Expanded(
              child: ListaAssincrona<Materia>(
                valor: materias,
                aoRecarregar: () => _recarregar(ref),
                cabecalho: [
                  _CartaoRevisaoDoDia(
                    aoTocar: () => context.push(Rotas.revisao()),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Minhas matérias',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
                vazio: EstadoVazio(
                  icone: AppIcones.estudar,
                  titulo: 'Nenhuma matéria ainda',
                  mensagem:
                      'Crie sua primeira matéria para organizar assuntos e '
                      'anotações.',
                  acao: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () => _abrirFormulario(context),
                    icon: const Icon(AppIcones.adicionar, size: 20),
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
      ),
    );
  }
}

/// Atalho violeta para a fila de revisão do dia (flashcards são da IA).
class _CartaoRevisaoDoDia extends StatelessWidget {
  const _CartaoRevisaoDoDia({required this.aoTocar});

  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final tema = Theme.of(context);
    final raio = BorderRadius.circular(24);
    return Material(
      color: c.iaSuave,
      borderRadius: raio,
      child: InkWell(
        borderRadius: raio,
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: c.ia,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(AppIcones.flashcards, color: c.noIa, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Revisão do dia',
                      style: tema.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Revise os flashcards que vencem hoje',
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: c.iaTexto,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(AppIcones.avancar, color: c.iaTexto),
            ],
          ),
        ),
      ),
    );
  }
}
