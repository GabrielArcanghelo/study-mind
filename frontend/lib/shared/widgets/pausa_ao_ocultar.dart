import 'package:flutter/widgets.dart';

/// Avisa quando o app vai para segundo plano (ou a aba do navegador fica
/// oculta) e quando volta, para os cronômetros de resposta não contarem
/// esse tempo.
class PausaAoOcultar extends StatefulWidget {
  const PausaAoOcultar({
    super.key,
    required this.aoOcultar,
    required this.aoMostrar,
    required this.child,
  });

  final VoidCallback aoOcultar;
  final VoidCallback aoMostrar;
  final Widget child;

  @override
  State<PausaAoOcultar> createState() => _PausaAoOcultarState();
}

class _PausaAoOcultarState extends State<PausaAoOcultar> {
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    // Lê o widget atual a cada evento: os callbacks podem mudar no rebuild.
    _ciclo = AppLifecycleListener(
      onHide: () => widget.aoOcultar(),
      onShow: () => widget.aoMostrar(),
    );
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
