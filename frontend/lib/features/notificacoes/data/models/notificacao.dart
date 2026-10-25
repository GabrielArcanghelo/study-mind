import '../../../../core/utils/datas.dart';

/// Tipos que o back-end gera hoje (`notificacoes.tipo`). Um tipo novo, ainda
/// desconhecido pelo app, cai em [desconhecido] em vez de quebrar a lista.
enum TipoNotificacao {
  lembrete,
  atrasada,
  perdida,
  sequenciaEmRisco,
  metaDiaria,
  metaSemanal,
  teste,
  desconhecido;

  static TipoNotificacao daApi(String? valor) => switch (valor) {
    'lembrete' => TipoNotificacao.lembrete,
    'atrasada' => TipoNotificacao.atrasada,
    'perdida' => TipoNotificacao.perdida,
    'sequencia_em_risco' => TipoNotificacao.sequenciaEmRisco,
    'meta_diaria' => TipoNotificacao.metaDiaria,
    'meta_semanal' => TipoNotificacao.metaSemanal,
    'teste' => TipoNotificacao.teste,
    _ => TipoNotificacao.desconhecido,
  };
}

/// Notificação, como vem de `GET /notificacoes`:
/// `{"id", "tipo", "titulo", "corpo", "status", "id_sessao_estudo",
/// "agendado_para", "enviado_em", "lida", "lida_em"}`.
class Notificacao {
  const Notificacao({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.corpo,
    required this.status,
    this.idSessaoEstudo,
    this.agendadoPara,
    this.enviadoEm,
    this.lida = false,
  });

  factory Notificacao.fromJson(Map<String, dynamic> json) => Notificacao(
    id: json['id'] as int,
    tipo: TipoNotificacao.daApi(json['tipo'] as String?),
    titulo: json['titulo'] as String,
    corpo: json['corpo'] as String,
    status: json['status'] as String,
    idSessaoEstudo: json['id_sessao_estudo'] as int?,
    agendadoPara: Datas.lerDaApi(json['agendado_para']),
    enviadoEm: Datas.lerDaApi(json['enviado_em']),
    lida: json['lida'] as bool? ?? false,
  );

  final int id;
  final TipoNotificacao tipo;
  final String titulo;
  final String corpo;

  /// `pendente`, `enviada` ou `falhou` (estado do push, não da leitura).
  final String status;

  /// Sessão de estudo ligada à notificação (lembrete, atrasada, perdida).
  final int? idSessaoEstudo;

  /// Quando a notificação foi gerada. É o horário mostrado ao aluno.
  final DateTime? agendadoPara;

  /// `null` quando o push não foi enviado.
  final DateTime? enviadoEm;

  final bool lida;

  /// Horário para exibir: a geração, ou o envio se for tudo o que existe.
  DateTime? get momento => agendadoPara ?? enviadoEm;

  /// Avisos de meta diária ou semanal: levam ao card de metas do Início.
  bool get ehDeMeta =>
      tipo == TipoNotificacao.metaDiaria || tipo == TipoNotificacao.metaSemanal;
}
