import '../../../../core/router/rotas.dart';
import 'notificacao.dart';

/// Tela que uma notificação abre. Único lugar com essa regra: serve ao toque
/// no push (web e Android), à abertura pela Splash e à lista de notificações.
String destinoDaNotificacao(TipoNotificacao tipo, int? idSessao) {
  if (idSessao != null && idSessao > 0) return Rotas.sessao(idSessao);
  return switch (tipo) {
    TipoNotificacao.metaDiaria ||
    TipoNotificacao.metaSemanal ||
    TipoNotificacao.sequenciaEmRisco => Rotas.inicio,
    _ => Rotas.notificacoes,
  };
}

/// Destino vindo da URL da Splash, quando o service worker abre o app com
/// `?tipo=&id_sessao=`. `null` sem esses parâmetros: é a abertura normal.
///
/// A URL só carrega tipo e número, nunca uma rota: o caminho final sai sempre
/// de [destinoDaNotificacao], então um link alterado não leva a lugar indevido.
String? destinoDaUrlDaSplash(Map<String, String> parametros) {
  final tipo = parametros[Rotas.parametroPushTipo];
  if (tipo == null) return null;
  return destinoDaNotificacao(
    TipoNotificacao.daApi(tipo),
    int.tryParse(parametros[Rotas.parametroPushSessao] ?? ''),
  );
}

/// Dados de um push, como o back-end envia em `data` (todos os valores são
/// texto): `{"titulo", "corpo", "id_notificacao", "tipo", "id_sessao"?}`.
/// Os cliques no web só trazem `tipo` e `id_sessao`.
class MensagemPush {
  const MensagemPush({
    required this.tipo,
    this.idSessao,
    this.titulo,
    this.corpo,
  });

  factory MensagemPush.deDados(Map<Object?, Object?> dados) => MensagemPush(
    tipo: TipoNotificacao.daApi(dados['tipo'] as String?),
    idSessao: int.tryParse(dados['id_sessao'] as String? ?? ''),
    titulo: dados['titulo'] as String?,
    corpo: dados['corpo'] as String?,
  );

  final TipoNotificacao tipo;
  final int? idSessao;
  final String? titulo;
  final String? corpo;

  String get destino => destinoDaNotificacao(tipo, idSessao);
}
