import 'dart:async';

import 'cliente_fcm.dart';
import 'dispositivos_repository.dart';
import 'models/mensagem_push.dart';

/// De onde vem o token de push do aparelho, e o que chega por push.
///
/// A implementação real é `ProvedorTokenPushFirebase`. [ProvedorTokenPushNulo]
/// é o padrão quando não há Firebase (e nos testes).
abstract class ProvedorTokenPush {
  /// Token atual do aparelho, ou `null` se push não está disponível/permitido.
  /// Nunca abre o pedido de permissão: isso é função de [pedirPermissao].
  Future<String?> obterToken();

  Future<PermissaoPush> permissao();
  Future<PermissaoPush> pedirPermissao();

  /// Invalida o token neste aparelho: novos envios para ele falham.
  Future<void> apagar();

  /// Emite quando o Firebase troca o token do aparelho.
  Stream<String> get aoRenovar;

  /// Mensagens recebidas com o app aberto.
  Stream<MensagemPush> get mensagens;

  /// Toques na notificação com o app já em execução.
  Stream<MensagemPush> get aberturas;

  /// Toque que abriu o app fechado.
  Future<MensagemPush?> aberturaInicial();
}

/// Sem Firebase: nunca há token, então nada é registrado.
class ProvedorTokenPushNulo implements ProvedorTokenPush {
  const ProvedorTokenPushNulo();

  @override
  Future<String?> obterToken() async => null;

  @override
  Future<PermissaoPush> permissao() async => PermissaoPush.indisponivel;

  @override
  Future<PermissaoPush> pedirPermissao() async => PermissaoPush.indisponivel;

  @override
  Future<void> apagar() async {}

  @override
  Stream<String> get aoRenovar => const Stream.empty();

  @override
  Stream<MensagemPush> get mensagens => const Stream.empty();

  @override
  Stream<MensagemPush> get aberturas => const Stream.empty();

  @override
  Future<MensagemPush?> aberturaInicial() async => null;
}

/// Mantém o aparelho registrado (ou não) no back-end.
///
/// - [sincronizar] depois que o aluno autenticar (login/cadastro/splash) e
///   quando o token for renovado;
/// - [removerDoAparelho] **antes** de o logout limpar os tokens de acesso,
///   porque o `DELETE /dispositivos` precisa estar autenticado;
/// - [apagarLocal] quando a sessão já acabou e não há como chamar a API.
class RegistroDispositivo {
  RegistroDispositivo({
    required this._repositorio,
    required this._provedor,
    PlataformaDispositivo? plataforma,
  }) : _plataforma = plataforma ?? PlataformaDispositivo.atual();

  final DispositivosRepository _repositorio;
  final ProvedorTokenPush _provedor;
  final PlataformaDispositivo? _plataforma;

  /// Registra o token atual. `false` se não há token (nada foi à rede).
  Future<bool> sincronizar() async {
    final token = await _provedor.obterToken();
    if (token == null || token.isEmpty) return false;
    if (token.length > DispositivosRepository.tamanhoMaximoToken) return false;

    await _repositorio.registrar(tokenFcm: token, plataforma: _plataforma);
    return true;
  }

  /// Remove o token atual. `false` se não há token ou se já não estava
  /// registrado.
  Future<bool> desregistrar() async {
    final token = await _provedor.obterToken();
    if (token == null || token.isEmpty) return false;
    return _repositorio.remover(token);
  }

  /// Tira o aparelho do servidor e invalida o token. Nunca lança erro e tem
  /// tempo [limite]: o "Sair" precisa funcionar mesmo sem servidor. Se a
  /// remoção falhar, o token já estará invalidado e o back-end o apaga no
  /// próximo envio.
  Future<void> removerDoAparelho({
    Duration limite = const Duration(seconds: 5),
  }) async {
    Future<void> remover() async {
      try {
        await desregistrar();
      } on Object {
        // Segue para invalidar o token mesmo assim.
      }
      await apagarLocal();
    }

    try {
      await remover().timeout(limite);
    } on TimeoutException {
      // Passou do limite: o logout continua.
    }
  }

  /// Invalida o token só neste aparelho, sem chamar a nossa API. Nunca lança erro.
  Future<void> apagarLocal() async {
    try {
      await _provedor.apagar();
    } on Object {
      // O token continua válido até a próxima tentativa; nada a mostrar ao aluno.
    }
  }
}
