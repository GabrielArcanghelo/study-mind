import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../data/models/materia.dart';
import '../../providers/materias_provider.dart';
import 'seletor_cor.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';
import 'avatar_materia.dart';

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
      title: Text(
        editando ? 'Editar matéria' : 'Nova matéria',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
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
              CampoComRotulo(
                rotulo: 'Nome da matéria',
                child: TextFormField(
                  controller: _nome,
                  autofocus: true,
                  enabled: !envio.isLoading,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  validator: Validadores.nomeMateria,
                  onFieldSubmitted: (_) => _salvar(),
                  // Atualiza a prévia enquanto digita.
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(height: 20),
              CampoComRotulo(
                rotulo: 'Cor',
                child: SeletorCor(
                  corSelecionada: _cor,
                  aoSelecionar: (cor) => setState(() => _cor = cor),
                ),
              ),
              const SizedBox(height: 16),
              _Previa(nome: _nome.text, cor: _cor),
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

/// Como a matéria vai aparecer nas listas (inicial no tom da cor + nome).
class _Previa extends StatelessWidget {
  const _Previa({required this.nome, required this.cor});

  final String nome;
  final String? cor;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final tema = Theme.of(context).textTheme;
    final nome = this.nome.trim();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.fundo,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          AvatarMateria(nome: nome.isEmpty ? '?' : nome, cor: cor, tamanho: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Prévia', style: tema.bodySmall),
                Text(
                  nome.isEmpty ? 'Nome da matéria' : nome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tema.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
