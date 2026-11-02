import 'dart:async';

import 'cliente_fcm.dart';
import 'models/mensagem_push.dart';
import 'registro_dispositivo.dart';

/// Provedor real: o "token" é o Firebase Installation ID (FID), que substituiu
/// o token de registro descontinuado pelo Firebase.
class ProvedorTokenPushFirebase implements ProvedorTokenPush {
  ProvedorTokenPushFirebase(
    this._cliente, {
    this.limiteDoRegistro = const Duration(seconds: 10),
  });

  final ClienteFcm _cliente;
  final Duration limiteDoRegistro;

  final _renovacoes = StreamController<String>.broadcast();
  StreamSubscription<String>? _ouvinte;
  Completer<String>? _aguardandoFid;
  Future<String?>? _registroEmAndamento;
  String? _fid;

  void _ouvirRegistros() {
    _ouvinte ??= _cliente.aoRegistrar.listen((fid) {
      final anterior = _fid;
      _fid = fid;
      final aguardando = _aguardandoFid;
      if (aguardando != null && !aguardando.isCompleted) {
        aguardando.complete(fid);
      }
      // O primeiro registro já é enviado por quem o pediu; só a troca é novidade.
      if (anterior != null && anterior != fid) _renovacoes.add(fid);
    });
  }

  /// Só a permissão já concedida leva ao registro: o `register()` abriria o
  /// pedido do navegador, e isso só pode acontecer pelo botão de ativar.
  @override
  Future<String?> obterToken() async {
    if (await permissao() != PermissaoPush.concedida) return null;
    final atual = _fid;
    if (atual != null) return atual;
    return _registroEmAndamento ??= _registrar().whenComplete(
      () => _registroEmAndamento = null,
    );
  }

  Future<String?> _registrar() async {
    _ouvirRegistros();
    final aguardando = _aguardandoFid = Completer<String>();
    await _cliente.registrar();
    try {
      return await aguardando.future.timeout(limiteDoRegistro);
    } on TimeoutException {
      return null;
    }
  }

  @override
  Future<PermissaoPush> permissao() async {
    if (!await _cliente.disponivel()) return PermissaoPush.indisponivel;
    return _cliente.permissao();
  }

  @override
  Future<PermissaoPush> pedirPermissao() async {
    if (!await _cliente.disponivel()) return PermissaoPush.indisponivel;
    return _cliente.pedirPermissao();
  }

  @override
  Future<void> apagar() async {
    if (!await _cliente.disponivel()) return;
    await _cliente.desregistrar();
    _fid = null;
  }

  @override
  Stream<String> get aoRenovar => _renovacoes.stream;

  /// O Firebase só pode ser tocado depois de inicializado: a assinatura do
  /// stream real espera a inicialização, que roda em segundo plano.
  Stream<MensagemPush> _quandoDisponivel(Stream<MensagemPush> Function() real) =>
      Stream.fromFuture(
        _cliente.disponivel(),
      ).asyncExpand((disponivel) => disponivel ? real() : const Stream.empty());

  @override
  Stream<MensagemPush> get mensagens =>
      _quandoDisponivel(() => _cliente.mensagens);

  @override
  Stream<MensagemPush> get aberturas =>
      _quandoDisponivel(() => _cliente.aberturas);

  @override
  Future<MensagemPush?> aberturaInicial() async {
    if (!await _cliente.disponivel()) return null;
    return _cliente.aberturaInicial();
  }
}
