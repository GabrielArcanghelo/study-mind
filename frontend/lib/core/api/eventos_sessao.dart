import 'dart:async';

/// Canal pelo qual a camada HTTP avisa que a sessão acabou (refresh falhou).
///
/// Existe para o `core/` não depender da feature de autenticação: o
/// interceptor só publica o evento e quem cuida do estado de login escuta.
class EventosSessao {
  final _expiracoes = StreamController<String?>.broadcast();

  /// Cada evento traz a mensagem do `erro` do back-end no 401 que encerrou a
  /// sessão (ex.: "Sua senha foi alterada..."), ou `null` se não houver.
  Stream<String?> get expiracoes => _expiracoes.stream;

  void notificarExpiracao([String? mensagemDoServidor]) =>
      _expiracoes.add(mensagemDoServidor);

  Future<void> fechar() => _expiracoes.close();
}
