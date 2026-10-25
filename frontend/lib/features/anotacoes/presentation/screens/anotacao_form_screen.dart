import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../data/models/anotacao.dart';
import '../../providers/anotacoes_provider.dart';

/// Formulário em tela cheia para criar uma anotação no assunto, ou editar
/// quando [anotacaoId] é informado (o conteúdo pode ser longo).
class AnotacaoFormScreen extends ConsumerWidget {
  const AnotacaoFormScreen({
    super.key,
    required this.materiaId,
    required this.assuntoId,
    this.anotacaoId,
  });

  final int materiaId;
  final int assuntoId;
  final int? anotacaoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = anotacaoId;
    final editando = id != null;

    Widget corpo;
    if (!editando) {
      corpo = _Formulario(materiaId: materiaId, assuntoId: assuntoId);
    } else {
      // Na edição precisamos do conteúdo atual: a lista só traz resumos.
      corpo = ref
          .watch(anotacaoProvider(id))
          .when(
            loading: () => const Carregando(),
            error: (erro, _) => MensagemErro(
              mensagem: ApiException.mensagemDe(erro),
              aoTentarNovamente: () => ref.invalidate(anotacaoProvider(id)),
            ),
            data: (anotacao) => _Formulario(
              materiaId: materiaId,
              assuntoId: assuntoId,
              anotacao: anotacao,
            ),
          );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(editando ? 'Editar anotação' : 'Nova anotação'),
      ),
      body: corpo,
    );
  }
}

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario({
    required this.materiaId,
    required this.assuntoId,
    this.anotacao,
  });

  final int materiaId;
  final int assuntoId;
  final Anotacao? anotacao;

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _titulo;
  late final TextEditingController _conteudo;

  @override
  void initState() {
    super.initState();
    _titulo = TextEditingController(text: widget.anotacao?.titulo);
    _conteudo = TextEditingController(text: widget.anotacao?.conteudo);
  }

  @override
  void dispose() {
    _titulo.dispose();
    _conteudo.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formulario.currentState!.validate()) return;

    final controller = ref.read(anotacaoFormControllerProvider.notifier);
    final assunto = (materiaId: widget.materiaId, assuntoId: widget.assuntoId);
    final existente = widget.anotacao;
    final salvou = existente == null
        ? await controller.criar(
            assunto: assunto,
            titulo: _titulo.text,
            conteudo: _conteudo.text,
          )
        : await controller.atualizar(
            assunto: assunto,
            id: existente.id,
            titulo: _titulo.text,
            conteudo: _conteudo.text,
          );
    if (!salvou || !mounted) return;

    context.go(
      existente == null
          ? Rotas.assunto(widget.materiaId, widget.assuntoId)
          : Rotas.anotacao(widget.materiaId, widget.assuntoId, existente.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final envio = ref.watch(anotacaoFormControllerProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Form(
            key: _formulario,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (envio.hasError) ...[
                  AvisoErro(mensagem: ApiException.mensagemDe(envio.error!)),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _titulo,
                  enabled: !envio.isLoading,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  validator: Validadores.tituloAnotacao,
                  decoration: const InputDecoration(labelText: 'Título'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _conteudo,
                  enabled: !envio.isLoading,
                  minLines: 10,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  validator: Validadores.conteudoAnotacao,
                  decoration: const InputDecoration(
                    labelText: 'Conteúdo',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 24),
                BotaoPrincipal(
                  texto: 'Salvar',
                  carregando: envio.isLoading,
                  aoPressionar: _salvar,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
