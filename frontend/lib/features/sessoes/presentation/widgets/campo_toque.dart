import 'package:flutter/material.dart';

import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';

/// Campo com aparência de formulário que abre um seletor ao ser tocado
/// (data, horário): rótulo acima, ícone azul à esquerda e [erro] embaixo,
/// como um `TextFormField`.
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
    final c = context.coresSM;
    return CampoComRotulo(
      rotulo: rotulo,
      child: Semantics(
        button: true,
        label: '$rotulo: $valor',
        excludeSemantics: true,
        child: InkWell(
          onTap: aoTocar,
          borderRadius: BorderRadius.circular(AppRaios.campo),
          child: InputDecorator(
            isEmpty: false,
            decoration: InputDecoration(
              errorText: erro,
              enabled: aoTocar != null,
              prefixIcon: Icon(icone, size: 20, color: c.primaria),
            ),
            child: Text(
              valor,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                height: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
