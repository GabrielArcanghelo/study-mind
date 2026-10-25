import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../providers/formularios_auth_provider.dart';

/// "Reenviar código", liberado só depois de [intervalo].
///
/// O back-end ignora em silêncio pedidos com menos de 1 minuto de diferença
/// (para não revelar quais e-mails têm conta). A contagem aqui evita que o
/// aluno peça de novo achando que foi enviado, quando não foi.
class BotaoReenviarCodigo extends ConsumerStatefulWidget {
  const BotaoReenviarCodigo({
    super.key,
    required this.email,
    this.intervalo = const Duration(seconds: 60),
  });

  final String email;
  final Duration intervalo;

  @override
  ConsumerState<BotaoReenviarCodigo> createState() =>
      _BotaoReenviarCodigoState();
}

class _BotaoReenviarCodigoState extends ConsumerState<BotaoReenviarCodigo> {
  Timer? _timer;
  late int _segundosRestantes;

  @override
  void initState() {
    super.initState();
    // A tela abre logo depois de um pedido: a contagem já começa.
    _iniciarContagem();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _iniciarContagem() {
    _timer?.cancel();
    _segundosRestantes = widget.intervalo.inSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _segundosRestantes--);
      if (_segundosRestantes <= 0) timer.cancel();
    });
  }

  Future<void> _reenviar() async {
    final mensageiro = ScaffoldMessenger.of(context);
    final enviado = await ref
        .read(reenvioCodigoControllerProvider.notifier)
        .solicitar(widget.email);
    if (!mounted) return;

    if (enviado) {
      setState(_iniciarContagem);
      mensageiro.showSnackBar(
        const SnackBar(
          content: Text(
            'Pedido enviado. Confira seu e-mail e a caixa de spam.',
          ),
        ),
      );
    } else {
      final erro = ref.read(reenvioCodigoControllerProvider).error!;
      mensageiro.showSnackBar(
        SnackBar(content: Text(ApiException.mensagemDe(erro))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final enviando = ref.watch(reenvioCodigoControllerProvider).isLoading;
    final aguardando = _segundosRestantes > 0;

    return TextButton(
      // Esperando, o texto fica cinza legível (e não o cinza-claro padrão).
      style: TextButton.styleFrom(
        disabledForegroundColor: context.coresSM.textoSuave,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        textStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      onPressed: enviando || aguardando ? null : _reenviar,
      child: Text(
        aguardando
            ? 'Reenviar código em $_segundosRestantes s'
            : enviando
            ? 'Enviando...'
            : 'Reenviar código',
      ),
    );
  }
}
