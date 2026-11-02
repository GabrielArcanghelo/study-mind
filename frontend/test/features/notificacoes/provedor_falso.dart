import 'dart:async';

import 'package:study_mind/features/notificacoes/data/cliente_fcm.dart';
import 'package:study_mind/features/notificacoes/data/models/mensagem_push.dart';
import 'package:study_mind/features/notificacoes/data/registro_dispositivo.dart';

/// Provedor de push simulado, controlado pelo teste.
class ProvedorPushFalso implements ProvedorTokenPush {
  ProvedorPushFalso({
    this.token = 'fid-1',
    this.permissaoAtual = PermissaoPush.concedida,
    this.aoPedir = PermissaoPush.concedida,
    this.abertura,
  });

  String? token;
  PermissaoPush permissaoAtual;
  PermissaoPush aoPedir;
  MensagemPush? abertura;
  int vezesApagado = 0;
  int vezesPedido = 0;

  final renovacoes = StreamController<String>.broadcast();
  final mensagensRecebidas = StreamController<MensagemPush>.broadcast();
  final aberturasRecebidas = StreamController<MensagemPush>.broadcast();

  @override
  Future<String?> obterToken() async => token;

  @override
  Future<PermissaoPush> permissao() async => permissaoAtual;

  @override
  Future<PermissaoPush> pedirPermissao() async {
    vezesPedido++;
    permissaoAtual = aoPedir;
    return aoPedir;
  }

  @override
  Future<void> apagar() async => vezesApagado++;

  @override
  Stream<String> get aoRenovar => renovacoes.stream;

  @override
  Stream<MensagemPush> get mensagens => mensagensRecebidas.stream;

  @override
  Stream<MensagemPush> get aberturas => aberturasRecebidas.stream;

  @override
  Future<MensagemPush?> aberturaInicial() async => abertura;
}
