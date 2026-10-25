import 'package:dio/dio.dart';

import 'api_exception.dart';

/// Porta de entrada de todas as chamadas HTTP do app.
///
/// Os repositories usam só esta classe; nenhuma tela ou provider toca no dio.
/// Todo erro sai daqui como [ApiException].
class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  static const timeoutConexao = Duration(seconds: 10);
  static const timeoutPadrao = Duration(seconds: 15);

  /// O Gemini pode levar vários segundos para gerar flashcards,
  /// questionários e respostas do chat. O back-end desiste em no máximo
  /// ~90 s (2 tentativas de 40 s); esperar 120 s garante que o app sempre
  /// recebe a resposta dele (sucesso ou 502) antes de desistir.
  static const timeoutIa = Duration(seconds: 120);

  /// Opções comuns às instâncias do dio (com e sem interceptor de auth).
  static BaseOptions opcoesBase(String urlBase) => BaseOptions(
    baseUrl: urlBase,
    connectTimeout: timeoutConexao,
    receiveTimeout: timeoutPadrao,
    contentType: Headers.jsonContentType,
    responseType: ResponseType.json,
  );

  Future<dynamic> get(
    String caminho, {
    Map<String, dynamic>? parametros,
    bool rotaDeIa = false,
  }) {
    return _executar(
      () => _dio.get<dynamic>(
        caminho,
        queryParameters: parametros,
        options: _opcoes(rotaDeIa),
      ),
    );
  }

  Future<dynamic> post(String caminho, {Object? dados, bool rotaDeIa = false}) {
    return _executar(
      () =>
          _dio.post<dynamic>(caminho, data: dados, options: _opcoes(rotaDeIa)),
    );
  }

  Future<dynamic> put(String caminho, {Object? dados, bool rotaDeIa = false}) {
    return _executar(
      () => _dio.put<dynamic>(caminho, data: dados, options: _opcoes(rotaDeIa)),
    );
  }

  Future<dynamic> delete(String caminho, {Object? dados}) {
    return _executar(() => _dio.delete<dynamic>(caminho, data: dados));
  }

  Options? _opcoes(bool rotaDeIa) =>
      rotaDeIa ? Options(receiveTimeout: timeoutIa) : null;

  Future<dynamic> _executar(
    Future<Response<dynamic>> Function() requisicao,
  ) async {
    try {
      final resposta = await requisicao();
      return resposta.data;
    } on DioException catch (erro) {
      throw ApiException.deDioException(erro);
    }
  }
}
