import '../../../../core/utils/datas.dart';
import '../../../metas/data/models/metas.dart';
import 'sequencia.dart';

/// Resposta de `GET /dashboard`.
class Dashboard {
  const Dashboard({
    required this.sequencia,
    required this.metas,
    required this.materias,
  });

  factory Dashboard.fromJson(Map<String, dynamic> json) => Dashboard(
    sequencia: Sequencia.fromJson(json['sequencia'] as Map<String, dynamic>),
    metas: ProgressoMetas.fromJson(json['metas'] as Map<String, dynamic>),
    materias: (json['materias'] as List<dynamic>)
        .map((item) => DominioMateria.fromJson(item as Map<String, dynamic>))
        .toList(),
  );

  final Sequencia sequencia;
  final ProgressoMetas metas;
  final List<DominioMateria> materias;

  DominioMateria? materia(int id) =>
      materias.where((materia) => materia.id == id).firstOrNull;

  Map<String, dynamic> toJson() => {
    'sequencia': sequencia.toJson(),
    'metas': metas.toJson(),
    'materias': materias.map((materia) => materia.toJson()).toList(),
  };
}

/// Domínio de uma matéria: média dos assuntos já estudados.
class DominioMateria {
  const DominioMateria({
    required this.id,
    required this.nome,
    required this.assuntosEstudados,
    required this.totalAssuntos,
    required this.assuntos,
    this.cor,
    this.coeficienteMedio,
  });

  factory DominioMateria.fromJson(Map<String, dynamic> json) => DominioMateria(
    id: json['id'] as int,
    nome: json['nome'] as String,
    cor: json['cor'] as String?,
    coeficienteMedio: (json['coeficiente_medio'] as num?)?.toDouble(),
    assuntosEstudados: json['assuntos_estudados'] as int,
    totalAssuntos: json['total_assuntos'] as int,
    assuntos: (json['assuntos'] as List<dynamic>)
        .map((item) => DominioAssunto.fromJson(item as Map<String, dynamic>))
        .toList(),
  );

  final int id;
  final String nome;

  /// `#RRGGBB` ou `null`.
  final String? cor;

  /// De 0 a 100, já com o decaimento por tempo sem estudar.
  /// `null` se nenhum assunto da matéria foi estudado.
  final double? coeficienteMedio;
  final int assuntosEstudados;
  final int totalAssuntos;
  final List<DominioAssunto> assuntos;

  DominioMateria copiarCom({List<DominioAssunto>? assuntos}) => DominioMateria(
    id: id,
    nome: nome,
    cor: cor,
    coeficienteMedio: coeficienteMedio,
    assuntosEstudados: assuntosEstudados,
    totalAssuntos: totalAssuntos,
    assuntos: assuntos ?? this.assuntos,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nome': nome,
    'cor': cor,
    'coeficiente_medio': coeficienteMedio,
    'assuntos_estudados': assuntosEstudados,
    'total_assuntos': totalAssuntos,
    'assuntos': assuntos.map((assunto) => assunto.toJson()).toList(),
  };
}

/// Domínio de um assunto.
///
/// Assunto ainda não estudado vem só com `id`, `nome`, `coeficiente: null` e
/// `estudado: false`: os demais campos não existem na resposta.
class DominioAssunto {
  const DominioAssunto({
    required this.id,
    required this.nome,
    required this.estudado,
    this.coeficiente,
    this.totalInteracoes,
    this.interacoesCorretas,
    this.ultimaVezEstudado,
  });

  factory DominioAssunto.fromJson(Map<String, dynamic> json) => DominioAssunto(
    id: json['id'] as int,
    nome: json['nome'] as String,
    estudado: json['estudado'] as bool,
    coeficiente: (json['coeficiente'] as num?)?.toDouble(),
    totalInteracoes: json['total_interacoes'] as int?,
    interacoesCorretas: json['interacoes_corretas'] as int?,
    ultimaVezEstudado: Datas.lerDaApi(json['ultima_vez_estudado']),
  );

  final int id;
  final String nome;
  final bool estudado;

  /// De 0 a 100, já com o decaimento; `null` se ainda não estudado.
  final double? coeficiente;

  /// Revisões de flashcard + respostas de questionário.
  final int? totalInteracoes;
  final int? interacoesCorretas;

  /// Instante em UTC (exibido em UTC-3 por [Datas]).
  final DateTime? ultimaVezEstudado;

  Map<String, dynamic> toJson() => {
    'id': id,
    'nome': nome,
    'coeficiente': coeficiente,
    'estudado': estudado,
    // Mesmo formato da API: assunto não estudado não tem estes campos.
    if (estudado) ...{
      'total_interacoes': totalInteracoes,
      'interacoes_corretas': interacoesCorretas,
      'ultima_vez_estudado': ultimaVezEstudado?.toUtc().toIso8601String(),
    },
  };
}
