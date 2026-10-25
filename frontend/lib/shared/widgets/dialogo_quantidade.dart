import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/utils/validadores.dart';

/// Pergunta quantos itens gerar com IA. Devolve `null` se o aluno cancelar.
///
/// Os limites seguem o back-end: flashcards de 1 a 30, questões de 1 a 20.
Future<int?> pedirQuantidade(
  BuildContext context, {
  required String titulo,
  required String rotulo,
  required int maximo,
  int minimo = 1,
  int padrao = 10,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _DialogoQuantidade(
      titulo: titulo,
      rotulo: rotulo,
      minimo: minimo,
      maximo: maximo,
      padrao: padrao,
    ),
  );
}

class _DialogoQuantidade extends StatefulWidget {
  const _DialogoQuantidade({
    required this.titulo,
    required this.rotulo,
    required this.minimo,
    required this.maximo,
    required this.padrao,
  });

  final String titulo;
  final String rotulo;
  final int minimo;
  final int maximo;
  final int padrao;

  @override
  State<_DialogoQuantidade> createState() => _DialogoQuantidadeState();
}

class _DialogoQuantidadeState extends State<_DialogoQuantidade> {
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _quantidade = TextEditingController(
    text: '${widget.padrao}',
  );

  @override
  void dispose() {
    _quantidade.dispose();
    super.dispose();
  }

  void _confirmar() {
    if (!_formulario.currentState!.validate()) return;
    Navigator.pop(context, int.parse(_quantidade.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: Form(
        key: _formulario,
        child: TextFormField(
          controller: _quantidade,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _confirmar(),
          validator: Validadores.quantidadeEntre(widget.minimo, widget.maximo),
          decoration: InputDecoration(
            labelText: widget.rotulo,
            helperText: 'De ${widget.minimo} a ${widget.maximo}',
            prefixIcon: const Icon(Icons.auto_awesome_outlined),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 48)),
          onPressed: _confirmar,
          child: const Text('Gerar'),
        ),
      ],
    );
  }
}
