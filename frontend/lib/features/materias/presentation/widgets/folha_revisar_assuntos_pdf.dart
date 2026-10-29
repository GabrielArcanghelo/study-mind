import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/utils/texto.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../data/models/sugestao_assunto.dart';
import '../../providers/importar_pdf_provider.dart';
import 'item_sugestao_assunto.dart';

/// Abre a revisão das sugestões da IA. Devolve quantos assuntos foram
/// criados, ou `null` se o aluno fechou sem criar.
Future<int?> abrirRevisaoDeAssuntos(
  BuildContext context, {
  required int materiaId,
  required List<SugestaoAssunto> sugestoes,
  required Iterable<String> nomesExistentes,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    // Fechar sem querer (tocando fora) perderia a revisão inteira.
    isDismissible: false,
    constraints: const BoxConstraints(maxWidth: 720),
    builder: (_) => FolhaRevisarAssuntosPdf(
      materiaId: materiaId,
      sugestoes: sugestoes,
      nomesExistentes: nomesExistentes,
    ),
  );
}

/// Lista editável das sugestões: marcar, desmarcar e editar nome e
/// descrição. Só os marcados são enviados, todos numa única transação.
///
/// As sugestões cujo nome já existe na matéria chegam desmarcadas e só podem
/// ser marcadas depois de o aluno trocar o nome (o back-end recusaria o lote).
class FolhaRevisarAssuntosPdf extends ConsumerStatefulWidget {
  const FolhaRevisarAssuntosPdf({
    super.key,
    required this.materiaId,
    required this.sugestoes,
    required this.nomesExistentes,
  });

  final int materiaId;
  final List<SugestaoAssunto> sugestoes;
  final Iterable<String> nomesExistentes;

  @override
  ConsumerState<FolhaRevisarAssuntosPdf> createState() =>
      _FolhaRevisarAssuntosPdfState();
}

class _FolhaRevisarAssuntosPdfState
    extends ConsumerState<FolhaRevisarAssuntosPdf> {
  late final Set<String> _existentes;
  late List<SugestaoAssunto> _itens;
  late List<bool> _marcados;

  /// Erro encontrado antes de enviar (nomes repetidos entre os marcados).
  String? _erroLocal;

  @override
  void initState() {
    super.initState();
    _existentes = {
      for (final nome in widget.nomesExistentes) Texto.chaveDeComparacao(nome),
    };
    _itens = [for (final s in widget.sugestoes) _comSituacao(s)];
    _marcados = [for (final s in _itens) !s.jaExiste];
  }

  /// Recalcula o "já existe" no app: a lista da matéria pode ter mudado e o
  /// aluno pode editar o nome.
  SugestaoAssunto _comSituacao(SugestaoAssunto s) => SugestaoAssunto(
    nome: s.nome,
    descricao: s.descricao,
    jaExiste:
        s.jaExiste || _existentes.contains(Texto.chaveDeComparacao(s.nome)),
  );

  List<SugestaoAssunto> get _escolhidos => [
    for (var i = 0; i < _itens.length; i++)
      if (_marcados[i]) _itens[i],
  ];

  bool get _todosMarcados {
    final disponiveis = [
      for (var i = 0; i < _itens.length; i++)
        if (!_itens[i].jaExiste) i,
    ];
    return disponiveis.isNotEmpty && disponiveis.every((i) => _marcados[i]);
  }

  void _alternarTodos() {
    final marcar = !_todosMarcados;
    setState(() {
      _erroLocal = null;
      _marcados = [for (final s in _itens) marcar && !s.jaExiste];
    });
  }

  Future<void> _editar(int indice) async {
    final editado = await editarSugestao(context, _itens[indice]);
    if (editado == null || !mounted) return;
    setState(() {
      _erroLocal = null;
      // O nome de uma sugestão vinda da IA pode ter batido com um existente;
      // depois de editado, vale só a comparação com o nome novo.
      final semMarca = SugestaoAssunto(
        nome: editado.nome,
        descricao: editado.descricao,
      );
      _itens[indice] = _comSituacao(semMarca);
      _marcados[indice] = !_itens[indice].jaExiste;
    });
  }

  /// Nome repetido entre os marcados (o back-end recusaria com 409).
  String? _nomeRepetido(List<SugestaoAssunto> escolhidos) {
    final vistos = <String>{};
    for (final s in escolhidos) {
      if (!vistos.add(Texto.chaveDeComparacao(s.nome))) return s.nome;
    }
    return null;
  }

  Future<void> _criar() async {
    final escolhidos = _escolhidos;
    final repetido = _nomeRepetido(escolhidos);
    if (repetido != null) {
      setState(
        () => _erroLocal =
            'Há dois assuntos marcados com o nome “$repetido”. '
            'Edite ou desmarque um deles.',
      );
      return;
    }
    setState(() => _erroLocal = null);

    final criou = await ref
        .read(criarAssuntosEmLoteControllerProvider.notifier)
        .criar(materiaId: widget.materiaId, assuntos: escolhidos);
    if (criou && mounted) Navigator.pop(context, escolhidos.length);
  }

  @override
  Widget build(BuildContext context) {
    final envio = ref.watch(criarAssuntosEmLoteControllerProvider);
    final tema = Theme.of(context);
    final c = context.coresSM;
    final total = _itens.length;
    final escolhidos = _escolhidos.length;
    final erro =
        _erroLocal ??
        (envio.hasError ? ApiException.mensagemDe(envio.error!) : null);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Revisar assuntos', style: tema.textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  total == 1
                      ? 'A IA sugeriu 1 assunto a partir do PDF. '
                      : 'A IA sugeriu $total assuntos a partir do PDF. ',
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: c.textoSuave,
                  ),
                ),
                Text(
                  'Marque os que quer criar e toque no lápis para editar.',
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: c.textoSuave,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: envio.isLoading ? null : _alternarTodos,
                    child: Text(
                      _todosMarcados ? 'Desmarcar todos' : 'Marcar todos',
                    ),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              itemCount: total,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) => ItemSugestaoAssunto(
                sugestao: _itens[i],
                marcado: _marcados[i],
                habilitado: !envio.isLoading,
                aoAlternar: () => setState(() {
                  _erroLocal = null;
                  _marcados[i] = !_marcados[i];
                }),
                aoEditar: () => _editar(i),
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (erro != null) ...[
                  AvisoErro(mensagem: erro),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    TextButton(
                      onPressed: envio.isLoading
                          ? null
                          : () => Navigator.pop(context),
                      child: const Text('Cancelar'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 52),
                        ),
                        onPressed: escolhidos == 0 || envio.isLoading
                            ? null
                            : _criar,
                        child: envio.isLoading
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                escolhidos == 1
                                    ? 'Criar 1 assunto'
                                    : 'Criar $escolhidos assuntos',
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
