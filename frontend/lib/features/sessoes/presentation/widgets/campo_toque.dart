import 'package:flutter/material.dart';

/// Campo com aparência de formulário que abre um seletor ao ser tocado
/// (data, horário). Mostra [erro] embaixo, como um `TextFormField`.
class CampoToque extends StatelessWidget {
  const CampoToque({
    super.key,
    required this.rotulo,
    required this.valor,
    required this.icone,
    required this.aoTocar,
    this.erro,
  });

  final String rotulo;
  final String valor;
  final IconData icone;
  final VoidCallback? aoTocar;
  final String? erro;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: aoTocar,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        isEmpty: false,
        decoration: InputDecoration(
          labelText: rotulo,
          errorText: erro,
          enabled: aoTocar != null,
          suffixIcon: Icon(icone),
        ),
        child: Text(valor),
      ),
    );
  }
}
