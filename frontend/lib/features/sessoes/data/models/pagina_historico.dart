import 'sessao.dart';

/// Uma página de `GET /sessoes/historico`.
///
/// [total] e [tempoTotal] cobrem **todo o filtro**, não só os [itens] desta
/// página: é o que alimenta o resumo do topo da tela.
class PaginaHistorico {
  const PaginaHistorico({
    required this.itens,
    required this.total,
    required this.tempoTotal,
    required this.limite,
    required this.offset,
  });

  factory PaginaHistorico.fromJson(Map<String, dynamic> json) =>
      PaginaHistorico(
        itens: (json['itens'] as List<dynamic>)
            .map((item) => Sessao.fromJson(item as Map<String, dynamic>))
            .toList(),
        total: json['total'] as int,
        tempoTotal: Duration(seconds: json['tempo_total_segundos'] as int),
        limite: json['limite'] as int,
        offset: json['offset'] as int,
      );

  final List<Sessao> itens;
  final int total;
  final Duration tempoTotal;
  final int limite;
  final int offset;
}
