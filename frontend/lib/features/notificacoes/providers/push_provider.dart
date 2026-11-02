import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/app_router.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/models/mensagem_push.dart';
import 'notificacoes_provider.dart';

/// Permite mostrar o aviso de push em qualquer tela (ligada ao MaterialApp).
final chaveMensageiroApp = GlobalKey<ScaffoldMessengerState>();

/// Como abrir uma tela a partir do push. Separado para os testes conferirem
/// o destino sem montar o app inteiro.
final navegarPeloPushProvider = Provider<void Function(String destino)>(
  (ref) => (destino) => ref.read(routerProvider).go(destino),
);

/// Liga o push ao resto do app. O `app.dart` mantém este provider vivo.
///
/// - autenticou: registra o aparelho, se a permissão já existir;
/// - sessão expirou ou conta excluída: invalida o token. Não dá para chamar
///   `DELETE /dispositivos`, e o back-end apaga o registro no próximo envio.
///   (No "Sair" normal, quem cuida é o `AuthNotifier.sair`, antes de limpar.)
/// - mensagem com o app aberto: aviso na tela e sino atualizado;
/// - toque na notificação: abre a tela correspondente.
final pushProvider = Provider<void>((ref) {
  final provedor = ref.watch(provedorTokenPushProvider);
  final registro = ref.watch(registroDispositivoProvider);
  final navegar = ref.watch(navegarPeloPushProvider);
  var conferiuAberturaInicial = false;

  bool autenticado() => ref.read(authProvider) is AuthAutenticado;

  Future<void> sincronizar() async {
    try {
      await registro.sincronizar();
    } on Object {
      // A próxima abertura do app tenta de novo; nada a mostrar ao aluno.
    }
  }

  Future<void> abrirPelaAberturaInicial() async {
    if (conferiuAberturaInicial) return;
    conferiuAberturaInicial = true;
    try {
      final abertura = await provedor.aberturaInicial();
      if (abertura != null) navegar(abertura.destino);
    } on Object {
      // Sem destino, o app abre no Início, como sempre.
    }
  }

  ref.listen(authProvider, (anterior, atual) {
    final jaEstava = anterior is AuthAutenticado;
    if (atual is AuthAutenticado && !jaEstava) {
      sincronizar();
      abrirPelaAberturaInicial();
    } else if (atual is AuthNaoAutenticado &&
        jaEstava &&
        (atual.motivo != null || atual.aviso != null)) {
      registro.apagarLocal();
    }
  }, fireImmediately: true);

  final assinaturas = <StreamSubscription<Object?>>[
    provedor.aoRenovar.listen((_) {
      if (autenticado()) sincronizar();
    }),
    provedor.mensagens.listen((mensagem) {
      if (!autenticado()) return;
      ref.invalidate(listaNotificacoesProvider); // atualiza o contador do sino
      _mostrarAviso(mensagem, navegar);
    }),
    provedor.aberturas.listen((abertura) {
      if (autenticado()) navegar(abertura.destino);
    }),
  ];
  ref.onDispose(() {
    for (final assinatura in assinaturas) {
      assinatura.cancel();
    }
  });
});

void _mostrarAviso(MensagemPush mensagem, void Function(String) navegar) {
  final titulo = mensagem.titulo;
  final corpo = mensagem.corpo;
  chaveMensageiroApp.currentState?.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 6),
      persist: false,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (titulo != null)
            Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
          if (corpo != null) Text(corpo),
        ],
      ),
      action: SnackBarAction(
        label: 'Ver',
        onPressed: () => navegar(mensagem.destino),
      ),
    ),
  );
}
