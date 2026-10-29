import 'package:dio/dio.dart';

/// Erro padronizado de qualquer chamada à API.
///
/// Guarda o [statusCode] para que providers e telas decidam o que fazer
/// (ex.: 429 no chat, 502 nas rotas de IA) sem depender do texto da mensagem.
class ApiException implements Exception {
  const ApiException(this.mensagem, {this.statusCode});

  static const mensagemSemConexao = 'Erro de conexão com o servidor';
  static const mensagemTempoEsgotado =
      'O servidor demorou demais para responder. Tente novamente.';
  static const mensagemFalhaIa =
      'A IA está indisponível no momento. Tente novamente em instantes.';

  static const _tiposDeTimeout = {
    DioExceptionType.connectionTimeout,
    DioExceptionType.sendTimeout,
    DioExceptionType.receiveTimeout,
  };

  /// Converte o erro do dio no formato do back-end: `{"erro": "mensagem"}`.
  factory ApiException.deDioException(DioException erro) {
    final resposta = erro.response;
    if (resposta == null) {
      return ApiException(
        _tiposDeTimeout.contains(erro.type)
            ? mensagemTempoEsgotado
            : mensagemSemConexao,
      );
    }

    final status = resposta.statusCode;
    final dados = resposta.data;
    if (dados is Map && dados['erro'] is String) {
      return ApiException(dados['erro'] as String, statusCode: status);
    }
    return ApiException(
      'Erro inesperado no servidor (código $status).',
      statusCode: status,
    );
  }

  /// Texto para mostrar ao aluno a partir de qualquer erro capturado.
  /// Erros que não vieram da API (bugs) não expõem detalhes técnicos.
  static String mensagemDe(Object erro) => erro is ApiException
      ? erro.mensagem
      : 'Algo deu errado. Tente novamente.';

  /// Igual a [mensagemDe], mas para as rotas de geração com IA: no 502 o
  /// `erro` do back-end traz detalhes técnicos da exceção, então mostramos
  /// uma mensagem própria.
  static String mensagemParaIa(Object erro) =>
      erro is ApiException && erro.falhaDaIa
      ? mensagemFalhaIa
      : mensagemDe(erro);

  final String mensagem;

  /// `null` quando não houve resposta (servidor fora do ar, sem internet, timeout).
  final int? statusCode;

  bool get semConexao => statusCode == null;
  bool get naoAutorizado => statusCode == 401;

  /// Limite diário de uso da IA atingido (chat e leitura de PDF dividem o
  /// mesmo limite).
  bool get limiteDiarioAtingido => statusCode == 429;

  /// Falha do Gemini nas rotas de IA. A mensagem crua tem detalhes técnicos
  /// e não deve ser mostrada ao aluno.
  bool get falhaDaIa => statusCode == 502;

  /// Falhas que podem passar sozinhas (IA instável, rede, tempo esgotado):
  /// vale oferecer "Tentar novamente". Um arquivo recusado (400, 413), por
  /// exemplo, falharia igual na segunda vez.
  bool get falhaPassageira => falhaDaIa || semConexao;

  @override
  String toString() => mensagem;
}
