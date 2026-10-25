import 'dispositivos_repository.dart';

/// De onde vem o token de push do aparelho.
///
/// Hoje só existe [ProvedorTokenPushNulo]. Na etapa do FCM, a implementação
/// real (`firebase_messaging`) entra aqui, sem mudar mais nada.
abstract class ProvedorTokenPush {
  /// Token atual do aparelho, ou `null` se push não está disponível/permitido.
  Future<String?> obterToken();
}

/// Sem Firebase ainda: nunca há token, então nada é registrado.
class ProvedorTokenPushNulo implements ProvedorTokenPush {
  const ProvedorTokenPushNulo();

  @override
  Future<String?> obterToken() async => null;
}

/// Mantém o aparelho registrado (ou não) no back-end.
///
/// **Ainda não é chamado pelo app.** Na etapa do FCM:
/// - [sincronizar] depois que o aluno autenticar (login/cadastro/splash) e
///   quando o token for renovado;
/// - [desregistrar] **antes** de o logout limpar os tokens de acesso, porque
///   o `DELETE /dispositivos` precisa estar autenticado.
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
}
