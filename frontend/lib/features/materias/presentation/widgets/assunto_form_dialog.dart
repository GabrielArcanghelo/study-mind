import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../data/models/assunto.dart';
import '../../providers/assuntos_provider.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';

/// Diálogo para criar um assunto da matéria [materiaId], ou editar quando
/// [assunto] é informado.
class AssuntoFormDialog extends ConsumerStatefulWidget {
  const AssuntoFormDialog({super.key, required this.materiaId, this.assunto});

  final int materiaId;
  final Assunto? assunto;

  @override
  ConsumerState<AssuntoFormDialog> createState() => _AssuntoFormDialogState();
}

class _AssuntoFormDialogState extends ConsumerState<AssuntoFormDialog> {
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _nome;
  late final TextEditingController _descricao;

  @override
  void initState() {
    super.initState();
    _nome = TextEditingController(text: widget.assunto?.nome);
    _descricao = TextEditingController(text: widget.assunto?.descricao);
  }

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formulario.currentState!.validate()) return;
    final salvou = await ref
        .read(assuntoFormControllerProvider.notifier)
        .salvar(
          materiaId: widget.materiaId,
          id: widget.assunto?.id,
          nome: _nome.text,
          descricao: _descricao.text,
        );
    if (salvou && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final envio = ref.watch(assuntoFormControllerProvider);
    final editando = widget.assunto != null;

    return AlertDialog(
      title: Text(
        editando ? 'Editar assunto' : 'Novo assunto',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formulario,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (envio.hasError) ...[
                AvisoErro(mensagem: ApiException.mensagemDe(envio.error!)),
                const SizedBox(height: 16),
              ],
              CampoComRotulo(
                rotulo: 'Nome do assunto',
                child: TextFormField(
                  controller: _nome,
                  autofocus: true,
                  enabled: !envio.isLoading,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  validator: Validadores.nomeAssunto,
                ),
              ),
              const SizedBox(height: 16),
              CampoComRotulo(
                rotulo: 'Descrição (opcional)',
                child: TextFormField(
                  controller: _descricao,
                  enabled: !envio.isLoading,
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: envio.isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 48)),
          onPressed: envio.isLoading ? null : _salvar,
          child: envio.isLoading
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Salvar'),
        ),
      ],
    );
  }
}
