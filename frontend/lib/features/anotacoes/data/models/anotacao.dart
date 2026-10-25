import '../../../../core/utils/datas.dart';

/// Quem criou a anotação (`origem` no back-end: `usuario` ou `ia`).
enum OrigemAnotacao {
  usuario,
  ia;

  static OrigemAnotacao? deJson(Object? valor) => switch (valor) {
    'usuario' => OrigemAnotacao.usuario,
    'ia' => OrigemAnotacao.ia,
    _ => null,
  };
}

/// Item da listagem `GET .../assuntos/<id>/anotacoes`.
/// Não traz o `conteudo`: para abrir a anotação é preciso buscá-la.
class AnotacaoResumo {
  const AnotacaoResumo({
    required this.id,
    required this.titulo,
    this.origem,
    this.atualizadoEm,
  });

  factory AnotacaoResumo.fromJson(Map<String, dynamic> json) => AnotacaoResumo(
    id: json['id'] as int,
    titulo: json['titulo'] as String,
    origem: OrigemAnotacao.deJson(json['origem']),
    atualizadoEm: Datas.lerDaApi(json['atualizado_em']),
  );

  final int id;
  final String titulo;
  final OrigemAnotacao? origem;
  final DateTime? atualizadoEm;

  Map<String, dynamic> toJson() => {
    'id': id,
    'titulo': titulo,
    'origem': origem?.name,
    'atualizado_em': atualizadoEm?.toUtc().toIso8601String(),
  };
}

/// Anotação completa.
///
/// Cada rota devolve um subconjunto dos campos (o POST não traz
/// `atualizado_em`; o PUT não traz `origem` nem `criado_em`), por isso os
/// campos de metadados são opcionais. O detalhe (`GET /anotacoes/<id>`)
/// é a única resposta completa.
class Anotacao {
  const Anotacao({
    required this.id,
    required this.titulo,
    required this.conteudo,
    this.origem,
    this.criadoEm,
    this.atualizadoEm,
  });

  factory Anotacao.fromJson(Map<String, dynamic> json) => Anotacao(
    id: json['id'] as int,
    titulo: json['titulo'] as String,
    conteudo: json['conteudo'] as String,
    origem: OrigemAnotacao.deJson(json['origem']),
    criadoEm: Datas.lerDaApi(json['criado_em']),
    atualizadoEm: Datas.lerDaApi(json['atualizado_em']),
  );

  final int id;
  final String titulo;
  final String conteudo;
  final OrigemAnotacao? origem;
  final DateTime? criadoEm;
  final DateTime? atualizadoEm;

  bool get geradaPorIa => origem == OrigemAnotacao.ia;

  Map<String, dynamic> toJson() => {
    'id': id,
    'titulo': titulo,
    'conteudo': conteudo,
    'origem': origem?.name,
    'criado_em': criadoEm?.toUtc().toIso8601String(),
    'atualizado_em': atualizadoEm?.toUtc().toIso8601String(),
  };
}
