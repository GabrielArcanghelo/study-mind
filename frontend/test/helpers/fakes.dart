import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:study_mind/core/armazenamento/token_storage.dart';

/// Armazenamento em memória, no lugar do flutter_secure_storage
/// (que depende da plataforma e não roda em testes unitários).
class TokenStorageFalso implements TokenStorage {
  TokenStorageFalso({this.tokenAcesso, this.tokenAtualizacao, this.usuario});

  String? tokenAcesso;
  String? tokenAtualizacao;
  Map<String, dynamic>? usuario;

  @override
  Future<String?> lerTokenAcesso() async => tokenAcesso;

  @override
  Future<String?> lerTokenAtualizacao() async => tokenAtualizacao;

  @override
  Future<Map<String, dynamic>?> lerUsuario() async => usuario;

  @override
  Future<void> salvarSessao({
    required String tokenAcesso,
    required String tokenAtualizacao,
    required Map<String, dynamic> usuario,
  }) async {
    this.tokenAcesso = tokenAcesso;
    this.tokenAtualizacao = tokenAtualizacao;
    this.usuario = usuario;
  }

  @override
  Future<void> salvarTokenAcesso(String token) async => tokenAcesso = token;

  @override
  Future<void> salvarUsuario(Map<String, dynamic> usuario) async =>
      this.usuario = usuario;

  @override
  Future<void> limpar() async {
    tokenAcesso = null;
    tokenAtualizacao = null;
    usuario = null;
  }
}

/// Resposta simulada do servidor. O corpo é um objeto JSON (`Map`) ou, nas
/// listagens, um array (`List`).
class RespostaFalsa {
  const RespostaFalsa(this.status, [this.corpo = const {}]);
  final int status;
  final Object corpo;
}

/// "Servidor" falso: em vez de ir à rede, o dio chama [responder] e
/// registra cada requisição feita, para os testes conferirem.
class AdaptadorFalso implements HttpClientAdapter {
  AdaptadorFalso(this.responder);

  final Future<RespostaFalsa> Function(RequestOptions opcoes) responder;
  final List<RequestOptions> requisicoes = [];

  int chamadasPara(String caminho) =>
      requisicoes.where((r) => r.path == caminho).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requisicoes.add(options);
    final resposta = await responder(options);
    return ResponseBody.fromString(
      jsonEncode(resposta.corpo),
      resposta.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
