import 'dart:async';

import 'package:flutter/widgets.dart';

/// Redesenha [builder] a cada [intervalo], entregando o horário atual.
///
/// O timer aqui **só pede redesenho**: não conta nada. O tempo exibido é
/// sempre recalculado a partir de `agora` e das datas da API, então pausas
/// do `Timer` (app minimizado, aba do navegador em segundo plano) não
/// acumulam erro.
class ComRelogio extends StatefulWidget {
  const ComRelogio({
    super.key,
    required this.builder,
    this.intervalo = const Duration(seconds: 1),
  });

  final Widget Function(BuildContext context, DateTime agora) builder;
  final Duration intervalo;

  @override
  State<ComRelogio> createState() => _ComRelogioState();
}

class _ComRelogioState extends State<ComRelogio> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.intervalo, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, DateTime.now());
}
