import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/paleta_materias.dart';
import '../../providers/acoes_sessao_provider.dart';
import '../../providers/sessoes_provider.dart';

/// Abre a escolha do assunto do "Estudar agora" (US06).
Future<void> abrirEstudarAgora(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 720),
    builder: (_) => const FolhaEstudarAgora(),
  );
}

/// Todos os assuntos, agrupados por matéria e já visíveis (nenhum clique
/// para expandir), com o último assunto estudado pré-selecionado.
///
/// Cliques a partir do Início (RNF02):
/// - caso comum: "Estudar agora" → "Iniciar" = **2**;
/// - outro assunto: "Estudar agora" → assunto → "Iniciar" = **3**.
/// A matéria vem junto com o assunto (RN03), por isso não é um passo à parte.
class FolhaEstudarAgora extends ConsumerStatefulWidget {
  const FolhaEstudarAgora({super.key});

  @override
  ConsumerState<FolhaEstudarAgora> createState() => _FolhaEstudarAgoraState();
}

class _FolhaEstudarAgoraState extends ConsumerState<FolhaEstudarAgora> {
  /// Escolha do aluno; `null` = usar a sugestão do servidor.
  int? _escolhido;

  /// Preenchido quando o iniciar falha porque já há uma sessão em andamento.
  int? _idOutraEmAndamento;

  final _chaveSelecionado = GlobalKey();
  bool _rolouAteSelecionado = false;

  Future<void> _iniciar(int idAssunto) async {
    setState(() => _idOutraEmAndamento = null);
    final router = GoRouter.of(context);
    final navegador = Navigator.of(context);

    final sessao = await ref
        .read(estudarAgoraControllerProvider.notifier)
        .iniciar(idAssunto);
    if (!mounted) return;
    if (sessao != null) {
      navegador.pop();
      router.go(Rotas.sessao(sessao.id));
      return;
    }

    final erro = ref.read(estudarAgoraControllerProvider).error;
    if (erro is! ApiException || erro.statusCode != 409) return;
    try {
      final contexto = await ref.read(contextoEstudarAgoraProvider.future);
      if (mounted) {
        setState(() => _idOutraEmAndamento = contexto.sessaoEmAndamento?.id);
      }
    } on Object {
      // Sem o contexto, fica só a mensagem de erro.
    }
  }

  void _irPara(String rota) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go(rota);
  }

  /// Na primeira vez que a lista aparece, rola até o assunto sugerido.
  void _rolarAteSelecionado() {
    if (_rolouAteSelecionado) return;
    _rolouAteSelecionado = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final alvo = _chaveSelecionado.currentContext;
      if (alvo != null && alvo.mounted) {
        Scrollable.ensureVisible(alvo, alignment: 0.5);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final catalogo = ref.watch(catalogoAssuntosProvider);
    // A sugestão é só conveniência: se falhar, a folha funciona sem ela.
    final contexto = ref.watch(contextoEstudarAgoraProvider);
    final alturaMaxima = MediaQuery.sizeOf(context).height * 0.85;

    final Widget corpo;
    if (catalogo.isLoading && !catalogo.hasValue ||
        contexto.isLoading && !contexto.hasValue) {
      corpo = const Padding(padding: EdgeInsets.all(32), child: Carregando());
    } else if (catalogo.hasError && !catalogo.hasValue) {
      corpo = MensagemErro(
        mensagem: ApiException.mensagemDe(catalogo.error!),
        aoTentarNovamente: () => ref.invalidate(catalogoAssuntosProvider),
      );
    } else {
      corpo = _conteudo(
        context,
        catalogo.requireValue,
        contexto.value?.idAssuntoSugerido,
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: alturaMaxima),
      child: corpo,
    );
  }

  Widget _conteudo(
    BuildContext context,
    CatalogoAssuntos catalogo,
    int? idSugerido,
  ) {
    final semAssuntos = catalogo.materias.every(
      (materia) => materia.assuntos.isEmpty,
    );
    if (semAssuntos) {
      return EstadoVazio(
        icone: AppIcones.estudar,
        titulo: 'Nenhum assunto para estudar',
        mensagem:
            'Toda sessão fica ligada a um assunto de uma matéria. '
            'Cadastre o primeiro na aba Estudar.',
        acao: FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: () => _irPara(Rotas.estudar),
          icon: const Icon(AppIcones.seta, size: 20),
          label: const Text('Ir para Estudar'),
        ),
      );
    }

    final selecionado = catalogo.assunto(_escolhido ?? idSugerido);
    if (selecionado != null) _rolarAteSelecionado();
    final tema = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Estudar agora', style: tema.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Escolha o assunto. O cronômetro começa ao tocar em Iniciar.',
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: context.coresSM.textoSuave,
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            children: [
              for (final materia in catalogo.materias)
                ..._itensDaMateria(context, materia, selecionado?.assuntoId),
            ],
          ),
        ),
        const Divider(height: 1),
        _Rodape(
          selecionado: selecionado,
          idOutraEmAndamento: _idOutraEmAndamento,
          aoIniciar: _iniciar,
          aoVerOutra: (id) => _irPara(Rotas.sessao(id)),
        ),
      ],
    );
  }

  List<Widget> _itensDaMateria(
    BuildContext context,
    MateriaDoCatalogo materia,
    int? idSelecionado,
  ) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final cor = context.coresMateria(materia.cor).cor;

    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
        child: Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                materia.nome,
                style: tema.textTheme.titleSmall?.copyWith(
                  color: c.textoSuave,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ),
      ),
      if (materia.assuntos.isEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'Sem assuntos — cadastre um na aba Estudar',
            style: tema.textTheme.bodySmall,
          ),
        ),
      for (final assunto in materia.assuntos)
        Padding(
          key: assunto.assuntoId == idSelecionado ? _chaveSelecionado : null,
          padding: const EdgeInsets.only(bottom: 8),
          child: _ItemAssunto(
            nome: assunto.assuntoNome,
            selecionado: assunto.assuntoId == idSelecionado,
            aoTocar: () => setState(() => _escolhido = assunto.assuntoId),
          ),
        ),
    ];
  }
}

/// Assunto como cartão com "rádio"; o escolhido fica azul.
class _ItemAssunto extends StatelessWidget {
  const _ItemAssunto({
    required this.nome,
    required this.selecionado,
    required this.aoTocar,
  });

  final String nome;
  final bool selecionado;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final raio = BorderRadius.circular(AppRaios.cartao);
    return Semantics(
      selected: selecionado,
      button: true,
      child: Material(
        color: selecionado ? c.primariaSuave : c.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: raio,
          side: BorderSide(
            color: selecionado ? c.primaria : c.borda,
            width: selecionado ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: raio,
          onTap: aoTocar,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    selecionado ? AppIcones.marcado : AppIcones.naoMarcado,
                    size: 22,
                    color: selecionado ? c.primaria : c.textoSuave,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      nome,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        height: 1.3,
                        fontWeight: selecionado ? FontWeight.w600 : null,
                      ),
                    ),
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

/// Assunto escolhido, erro (se houver) e o botão Iniciar.
class _Rodape extends ConsumerWidget {
  const _Rodape({
    required this.selecionado,
    required this.idOutraEmAndamento,
    required this.aoIniciar,
    required this.aoVerOutra,
  });

  final AssuntoDoCatalogo? selecionado;
  final int? idOutraEmAndamento;
  final ValueChanged<int> aoIniciar;
  final ValueChanged<int> aoVerOutra;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final acao = ref.watch(estudarAgoraControllerProvider);
    final selecionado = this.selecionado;
    final idOutra = idOutraEmAndamento;

    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (acao.hasError) ...[
            AvisoErro(mensagem: ApiException.mensagemDe(acao.error!)),
            if (idOutra != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: () => aoVerOutra(idOutra),
                icon: const Icon(AppIcones.timer, size: 18),
                label: const Text('Ver sessão em andamento'),
              ),
            ],
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Você vai estudar', style: tema.textTheme.bodySmall),
                    Text(
                      selecionado == null
                          ? 'Nenhum assunto escolhido'
                          : '${selecionado.materiaNome} › '
                                '${selecionado.assuntoNome}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(128, 52)),
                onPressed: selecionado == null || acao.isLoading
                    ? null
                    : () => aoIniciar(selecionado.assuntoId),
                icon: acao.isLoading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(AppIcones.iniciar, size: 20),
                label: const Text('Iniciar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
