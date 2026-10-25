import '../../../../core/utils/datas.dart';
import 'sessao.dart';

/// Atalhos de período do histórico. O [codigo] é o valor de `?periodo=`.
enum PeriodoHistorico {
  ultimos7Dias('7d', 'Últimos 7 dias'),
  ultimos30Dias('30d', 'Últimos 30 dias'),
  esteMes('mes', 'Este mês'),
  personalizado('custom', 'Personalizado');

  const PeriodoHistorico(this.codigo, this.rotulo);

  final String codigo;
  final String rotulo;

  static PeriodoHistorico? daUrl(String? valor) =>
      values.where((periodo) => periodo.codigo == valor).firstOrNull;
}

/// Status que o histórico aceita (as sessões passadas).
const statusDoHistorico = [
  StatusSessao.concluida,
  StatusSessao.cancelada,
  StatusSessao.perdida,
];

/// Filtros do histórico. Vivem na **URL** (`?materia=&status=&periodo=&de=&ate=`)
/// e por isso sobrevivem ao F5.
///
/// Os atalhos ficam relativos na URL (`7d` em vez de duas datas): ao
/// recarregar amanhã, "últimos 7 dias" continua sendo os últimos 7 dias.
/// Tem igualdade por valor, para servir de argumento de `family`.
class FiltroHistorico {
  const FiltroHistorico({
    this.materiaId,
    this.status,
    this.periodo = periodoPadrao,
    this.de,
    this.ate,
  });

  /// Sem filtros na URL, o histórico mostra os últimos 30 dias.
  static const periodoPadrao = PeriodoHistorico.ultimos30Dias;

  /// Período personalizado (já com as duas datas, `de` ≤ `ate`).
  FiltroHistorico.personalizado({
    this.materiaId,
    this.status,
    required DataCalendario this.de,
    required DataCalendario this.ate,
  }) : periodo = PeriodoHistorico.personalizado;

  /// Lê os parâmetros da URL, tolerando valores inválidos (link digitado à
  /// mão): cada campo inválido é ignorado e volta ao padrão.
  factory FiltroHistorico.daQuery(Map<String, String> query) {
    final materiaId = int.tryParse(query['materia'] ?? '');
    final status = statusDoHistorico
        .where((status) => status.paraApi == query['status'])
        .firstOrNull;
    final periodo =
        PeriodoHistorico.daUrl(query['periodo']) ??
        PeriodoHistorico.ultimos30Dias;

    if (periodo == PeriodoHistorico.personalizado) {
      final de = _data(query['de']);
      final ate = _data(query['ate']);
      // Personalizado sem as duas datas (ou invertidas) não faz sentido.
      if (de != null && ate != null && !de.depoisDe(ate)) {
        return FiltroHistorico.personalizado(
          materiaId: materiaId,
          status: status,
          de: de,
          ate: ate,
        );
      }
      return FiltroHistorico(
        materiaId: materiaId != null && materiaId > 0 ? materiaId : null,
        status: status,
      );
    }
    return FiltroHistorico(
      materiaId: materiaId != null && materiaId > 0 ? materiaId : null,
      status: status,
      periodo: periodo,
    );
  }

  static DataCalendario? _data(String? valor) {
    if (valor == null) return null;
    try {
      return DataCalendario.daApi(valor);
    } on FormatException {
      return null;
    }
  }

  final int? materiaId;
  final StatusSessao? status;
  final PeriodoHistorico periodo;

  /// Só no período personalizado; ambos inclusivos (dias do aluno, UTC-3).
  final DataCalendario? de;
  final DataCalendario? ate;

  /// `true` quando algo difere do padrão (matéria, status ou outro período).
  bool get temFiltrosAtivos =>
      materiaId != null || status != null || periodo != periodoPadrao;

  /// Parâmetros da URL. O que é padrão não vai: a URL sem filtros já
  /// significa "últimos 30 dias".
  Map<String, String> paraQuery() => {
    if (materiaId != null) 'materia': '$materiaId',
    if (status != null) 'status': status!.paraApi,
    if (periodo != periodoPadrao) 'periodo': periodo.codigo,
    if (periodo == PeriodoHistorico.personalizado &&
        de != null &&
        ate != null) ...{
      'de': de!.paraApi(),
      'ate': ate!.paraApi(),
    },
  };

  /// Cópia com campos trocados. [semMateria] e [semStatus] limpam o campo
  /// (não dá para distinguir "não mudar" de "limpar" só com `null`).
  FiltroHistorico copiarCom({
    int? materiaId,
    bool semMateria = false,
    StatusSessao? status,
    bool semStatus = false,
  }) {
    final novaMateria = semMateria ? null : (materiaId ?? this.materiaId);
    final novoStatus = semStatus ? null : (status ?? this.status);
    if (periodo == PeriodoHistorico.personalizado &&
        de != null &&
        ate != null) {
      return FiltroHistorico.personalizado(
        materiaId: novaMateria,
        status: novoStatus,
        de: de!,
        ate: ate!,
      );
    }
    return FiltroHistorico(
      materiaId: novaMateria,
      status: novoStatus,
      periodo: periodo,
    );
  }

  /// Troca o período. Para [PeriodoHistorico.personalizado] use
  /// [FiltroHistorico.personalizado].
  FiltroHistorico comPeriodo(PeriodoHistorico novo) =>
      FiltroHistorico(materiaId: materiaId, status: status, periodo: novo);

  /// Intervalo de dias do aluno (ambos inclusivos) para o [hoje] informado.
  ({DataCalendario de, DataCalendario ate}) intervalo(DataCalendario hoje) {
    return switch (periodo) {
      PeriodoHistorico.ultimos7Dias => (de: hoje.somarDias(-6), ate: hoje),
      PeriodoHistorico.ultimos30Dias => (de: hoje.somarDias(-29), ate: hoje),
      PeriodoHistorico.esteMes => (
        de: DataCalendario(hoje.ano, hoje.mes, 1),
        ate: hoje,
      ),
      PeriodoHistorico.personalizado => (de: de ?? hoje, ate: ate ?? hoje),
    };
  }

  /// Instantes UTC para a API: `de` inclusive (00:00 UTC-3 do primeiro dia) e
  /// `ate` **exclusivo** (00:00 UTC-3 do dia seguinte ao último).
  ({DateTime de, DateTime ate}) paraApi(DataCalendario hoje) {
    final dias = intervalo(hoje);
    return (
      de: dias.de.inicioNoAluno(),
      ate: dias.ate.somarDias(1).inicioNoAluno(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FiltroHistorico &&
      other.materiaId == materiaId &&
      other.status == status &&
      other.periodo == periodo &&
      other.de == de &&
      other.ate == ate;

  @override
  int get hashCode => Object.hash(materiaId, status, periodo, de, ate);
}
