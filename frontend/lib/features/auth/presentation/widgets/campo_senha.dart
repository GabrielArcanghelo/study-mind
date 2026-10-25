import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';

/// Campo de senha com o rótulo acima e um botão para mostrar/ocultar o texto.
class CampoSenha extends StatefulWidget {
  const CampoSenha({
    super.key,
    required this.controller,
    required this.rotulo,
    required this.validator,
    this.autofillHints,
    this.textInputAction = TextInputAction.next,
    this.aoConfirmar,
    this.aoAlterar,
  });

  final TextEditingController controller;
  final String rotulo;
  final FormFieldValidator<String> validator;
  final Iterable<String>? autofillHints;
  final TextInputAction textInputAction;
  final VoidCallback? aoConfirmar;

  /// Chamado a cada tecla (ex.: habilitar um botão só com a senha preenchida).
  final ValueChanged<String>? aoAlterar;

  @override
  State<CampoSenha> createState() => _CampoSenhaState();
}

class _CampoSenhaState extends State<CampoSenha> {
  bool _oculta = true;

  @override
  Widget build(BuildContext context) {
    return CampoComRotulo(
      rotulo: widget.rotulo,
      child: TextFormField(
        controller: widget.controller,
        obscureText: _oculta,
        autofillHints: widget.autofillHints,
        textInputAction: widget.textInputAction,
        onFieldSubmitted: (_) => widget.aoConfirmar?.call(),
        onChanged: widget.aoAlterar,
        validator: widget.validator,
        decoration: InputDecoration(
          suffixIcon: IconButton(
            tooltip: _oculta ? 'Mostrar senha' : 'Ocultar senha',
            icon: Icon(
              _oculta ? AppIcones.mostrarSenha : AppIcones.ocultarSenha,
              size: 20,
            ),
            onPressed: () => setState(() => _oculta = !_oculta),
          ),
        ),
      ),
    );
  }
}
