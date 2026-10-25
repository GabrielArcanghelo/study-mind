import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../../materias/presentation/widgets/seletor_cor.dart';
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
        icone: Icons.school_outlined,
        titulo: 'Nenhum assunto para estudar',
        mensagem:
            'Toda sessão fica ligada a um assunto de uma matéria. '
            'Cadastre o primeiro na aba Estudar.',
        acao: FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: () => _irPara(Rotas.estudar),
          icon: const Icon(Icons.arrow_forward),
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
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Estudar agora', style: tema.textTheme.titleLarge),
              Text(
                'Escolha o assunto. O cronômetro começa ao tocar em Iniciar.',
                style: tema.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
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
    final cor = corDeHex(materia.cor) ?? tema.colorScheme.primary;

    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Row(
          children: [
            Icon(Icons.circle, size: 10, color: cor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(materia.nome, style: tema.textTheme.titleSmall),
            ),
          ],
        ),
      ),
      if (materia.assuntos.isEmpty)
        const ListTile(
          enabled: false,
          leading: Icon(Icons.radio_button_unchecked),
          title: Text('Sem assuntos — cadastre um na aba Estudar'),
        ),
      for (final assunto in materia.assuntos)
        ListTile(
          key: assunto.assuntoId == idSelecionado ? _chaveSelecionado : null,
          selected: assunto.assuntoId == idSelecionado,
          leading: Icon(
            assunto.assuntoId == idSelecionado
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
          ),
          title: Text(assunto.assuntoNome),
          onTap: () => setState(() => _escolhido = assunto.assuntoId),
        ),
    ];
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

    return Padding(
      padding: const EdgeInsets.all(16),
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
                icon: const Icon(Icons.timer_outlined),
                label: const Text('Ver sessão em andamento'),
              ),
            ],
            const SizedBox(height: 12),
          ],
          Text(
            selecionado == null
                ? 'Nenhum assunto escolhido'
                : '${selecionado.materiaNome} › ${selecionado.assuntoNome}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            onPressed: selecionado == null || acao.isLoading
                ? null
                : () => aoIniciar(selecionado.assuntoId),
            icon: acao.isLoading
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.play_arrow),
            label: const Text('Iniciar'),
          ),
        ],
      ),
    );
  }
}
