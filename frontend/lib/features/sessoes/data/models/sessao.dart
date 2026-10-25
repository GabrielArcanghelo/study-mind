import '../../../../core/utils/datas.dart';

/// Status gravado no back-end (`StatusSessao` em `models.py`).
enum StatusSessao {
  pendente,
  emAndamento,
  concluida,
  perdida,
  cancelada;

  /// Valor usado no JSON e no filtro `?status=`.
  String get paraApi => switch (this) {
    emAndamento => 'em_andamento',
    _ => name,
  };

  static StatusSessao daApi(String valor) => values.firstWhere(
    (status) => status.paraApi == valor,
    orElse: () => throw FormatException('Status de sessão inválido', valor),
  );
}

/// Tipo da sessão (`TipoSessao`). O app cria sempre `livre` (padrão do
/// back-end), mas lê qualquer um dos quatro.
enum TipoSessao {
  flashcard,
  questionario,
  anotacao,
  livre;

  static TipoSessao daApi(String? valor) =>
      values.where((tipo) => tipo.name == valor).firstOrNull ?? livre;
}

/// Espelha `_serializar` de `backend/app/routes/sessoes.py`.
///
/// Os campos extras de algumas respostas (`segundos_restantes` no iniciar,
/// `tempo_estudado_segundos` no concluir) são ignorados de propósito: os dois
/// são calculados a partir das datas (ver `regras_sessao.dart`).
class Sessao {
  const Sessao({
    required this.id,
    required this.titulo,
    required this.tipo,
    required this.inicioPrevisto,
    required this.fimPrevisto,
    required this.duracao,
    required this.status,
    this.imediata = false,
    this.idAssunto,
    this.iniciadaEm,
    this.concluidaEm,
  });

  factory Sessao.fromJson(Map<String, dynamic> json) => Sessao(
    id: json['id'] as int,
    titulo: json['titulo'] as String,
    idAssunto: json['id_assunto'] as int?,
    tipo: TipoSessao.daApi(json['tipo_sessao'] as String?),
    imediata: json['imediata'] as bool? ?? false,
    inicioPrevisto: Datas.lerDaApi(json['inicio_previsto'])!,
    fimPrevisto: Datas.lerDaApi(json['fim_previsto'])!,
    duracao: Duration(seconds: json['duracao_segundos'] as int),
    status: StatusSessao.daApi(json['status'] as String),
    iniciadaEm: Datas.lerDaApi(json['iniciada_em']),
    concluidaEm: Datas.lerDaApi(json['concluida_em']),
  );

  final int id;
  final String titulo;

  /// `null` quando a sessão não tem assunto (ou ele foi excluído).
  final int? idAssunto;
  final TipoSessao tipo;

  /// Criada pelo "Estudar agora": nasce em andamento, sem horário marcado, e
  /// o cronômetro é progressivo. Nela, [duracao] é o **teto** (4 h).
  final bool imediata;

  /// Instantes em UTC; exibidos em UTC-3 por [Datas].
  final DateTime inicioPrevisto;
  final DateTime fimPrevisto;

  /// Duração planejada (`fim_previsto − inicio_previsto`). É também a
  /// duração do timer, contada a partir de [iniciadaEm]. Na sessão
  /// [imediata], é o tempo máximo que pode ser registrado.
  final Duration duracao;
  final StatusSessao status;
  final DateTime? iniciadaEm;
  final DateTime? concluidaEm;

  Map<String, dynamic> toJson() => {
    'id': id,
    'titulo': titulo,
    'id_assunto': idAssunto,
    'tipo_sessao': tipo.name,
    'imediata': imediata,
    'inicio_previsto': Datas.paraApi(inicioPrevisto),
    'fim_previsto': Datas.paraApi(fimPrevisto),
    'duracao_segundos': duracao.inSeconds,
    'status': status.paraApi,
    'iniciada_em': _paraApiOuNulo(iniciadaEm),
    'concluida_em': _paraApiOuNulo(concluidaEm),
  };

  static String? _paraApiOuNulo(DateTime? instante) =>
      instante == null ? null : Datas.paraApi(instante);
}
