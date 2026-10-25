import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../data/models/materia.dart';
import '../../providers/materias_provider.dart';
import 'seletor_cor.dart';

/// Diálogo para criar uma matéria, ou editar quando [materia] é informada.
class MateriaFormDialog extends ConsumerStatefulWidget {
  const MateriaFormDialog({super.key, this.materia});

  final Materia? materia;

  @override
  ConsumerState<MateriaFormDialog> createState() => _MateriaFormDialogState();
}

class _MateriaFormDialogState extends ConsumerState<MateriaFormDialog> {
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _nome;
  String? _cor;

  @override
  void initState() {
    super.initState();
    _nome = TextEditingController(text: widget.materia?.nome);
    _cor = widget.materia?.cor;
  }

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formulario.currentState!.validate()) return;
    final salvou = await ref
        .read(materiaFormControllerProvider.notifier)
        .salvar(id: widget.materia?.id, nome: _nome.text, cor: _cor);
    if (salvou && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final envio = ref.watch(materiaFormControllerProvider);
    final editando = widget.materia != null;

    return AlertDialog(
      title: Text(editando ? 'Editar matéria' : 'Nova matéria'),
      content: SingleChildScrollView(
        child: Form(
          key: _formulario,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (envio.hasError) ...[
                AvisoErro(mensagem: ApiException.mensagemDe(envio.error!)),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _nome,
                autofocus: true,
                enabled: !envio.isLoading,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                validator: Validadores.nomeMateria,
                onFieldSubmitted: (_) => _salvar(),
                decoration: const InputDecoration(
                  labelText: 'Nome da matéria',
                  prefixIcon: Icon(Icons.menu_book_outlined),
                ),
              ),
              const SizedBox(height: 20),
              Text('Cor', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              SeletorCor(
                corSelecionada: _cor,
                aoSelecionar: (cor) => setState(() => _cor = cor),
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
