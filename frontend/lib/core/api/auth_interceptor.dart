import 'package:dio/dio.dart';

import '../armazenamento/token_storage.dart';

/// Injeta o token de acesso e renova a sessão quando ele expira.
///
/// Estende [QueuedInterceptorsWrapper]: os eventos são processados um de cada
/// vez, então só existe um refresh em andamento. Requisições que recebem 401
/// enquanto ele roda esperam na fila e depois reaproveitam o token novo.
class AuthInterceptor extends QueuedInterceptorsWrapper {
  // `this._campo` em parâmetro nomeado: quem chama usa o nome sem "_"
  // (storage:, dioSemAuth:, aoEncerrarSessao:).
  AuthInterceptor({
    required this._storage,
    required this._dioSemAuth,
    required this._aoEncerrarSessao,
  });

  final TokenStorage _storage;

  /// Instância do dio SEM este interceptor, usada no refresh e na repetição.
  /// Se usássemos a mesma instância, um 401 nelas cairia de novo nesta fila,
  /// que está ocupada esperando por elas: o app travaria.
  final Dio _dioSemAuth;

  /// Recebe o `erro` do 401 que encerrou a sessão, para o login explicar o
  /// motivo (ex.: senha alterada em outro aparelho).
  final void Function(String? mensagemDoServidor) _aoEncerrarSessao;

  static const rotaLogin = '/auth/login';
  static const rotaRegistrar = '/auth/registrar';
  static const rotaRefresh = '/auth/refresh';
  static const rotaEsqueciSenha = '/auth/esqueci-senha';
  static const rotaRedefinirSenha = '/auth/redefinir-senha';
  static const chaveRepetida = 'repetida';

  /// Rotas públicas: não levam token e um erro nelas nunca dispara refresh.
  static const _rotasSemToken = {
    rotaLogin,
    rotaRegistrar,
    rotaEsqueciSenha,
    rotaRedefinirSenha,
  };

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_rotasSemToken.contains(options.path)) {
      final token = await _storage.lerTokenAcesso();
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final opcoes = err.requestOptions;

    // Não é 401, ou é rota pública: o erro segue para a tela como está
    // (ex.: "Email ou senha inválidos.").
    if (err.response?.statusCode != 401 ||
        _rotasSemToken.contains(opcoes.path)) {
      return handler.next(err);
    }

    // O próprio refresh foi recusado, ou a repetição levou outro 401:
    // não adianta tentar de novo.
    if (opcoes.path == rotaRefresh || opcoes.extra[chaveRepetida] == true) {
      await _encerrarSessao(err);
      return handler.next(err);
    }

    try {
      final token = await _obterTokenValido(tokenUsado: _tokenDe(opcoes));
      if (token == null) {
        await _encerrarSessao(err);
        return handler.next(err);
      }
      handler.resolve(await _repetir(opcoes, token));
    } on DioException catch (erroNovo) {
      // 401 aqui = refresh recusado ou repetição recusada. Qualquer outro erro
      // (servidor fora do ar, 500...) não derruba a sessão: só é repassado.
      if (erroNovo.response?.statusCode == 401) await _encerrarSessao(erroNovo);
      handler.next(erroNovo);
    }
  }

  /// Devolve um token de acesso que vale a pena tentar, ou `null` se não há
  /// como renovar a sessão (sem token de atualização salvo).
  Future<String?> _obterTokenValido({required String? tokenUsado}) async {
    final tokenAtual = await _storage.lerTokenAcesso();
    // Outra requisição da fila já renovou o token: só reaproveita.
    if (tokenAtual != null && tokenAtual != tokenUsado) return tokenAtual;

    final tokenAtualizacao = await _storage.lerTokenAtualizacao();
    if (tokenAtualizacao == null) return null;

    final resposta = await _dioSemAuth.post<Map<String, dynamic>>(
      rotaRefresh,
      options: Options(headers: {'Authorization': 'Bearer $tokenAtualizacao'}),
    );
    final tokenNovo = resposta.data!['token_acesso'] as String;
    await _storage.salvarTokenAcesso(tokenNovo);
    return tokenNovo;
  }

  /// Repete a requisição original uma única vez, marcada como repetida.
  ///
  /// Um [FormData] (upload do PDF) só pode ser enviado uma vez: a repetição
  /// leva uma cópia dele, senão o dio recusaria o envio.
  Future<Response<dynamic>> _repetir(RequestOptions opcoes, String token) {
    final dados = opcoes.data;
    final novasOpcoes = opcoes.copyWith(
      data: dados is FormData ? dados.clone() : dados,
      headers: {...opcoes.headers, 'Authorization': 'Bearer $token'},
      extra: {...opcoes.extra, chaveRepetida: true},
    );
    return _dioSemAuth.fetch<dynamic>(novasOpcoes);
  }

  String? _tokenDe(RequestOptions opcoes) {
    final cabecalho = opcoes.headers['Authorization'];
    if (cabecalho is! String || !cabecalho.startsWith('Bearer ')) return null;
    return cabecalho.substring('Bearer '.length);
  }

  /// [erro] é o 401 que encerrou a sessão; o `erro` do JSON vai junto no aviso.
  Future<void> _encerrarSessao(DioException erro) async {
    await _storage.limpar();
    final dados = erro.response?.data;
    _aoEncerrarSessao(
      dados is Map && dados['erro'] is String ? dados['erro'] as String : null,
    );
  }
}
