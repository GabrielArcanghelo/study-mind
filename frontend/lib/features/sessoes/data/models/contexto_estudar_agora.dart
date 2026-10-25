import 'sessao.dart';

/// Espelha `GET /sessoes/estudar-agora` (`backend/app/routes/sessoes.py`):
/// o que o botão "Estudar agora" do Início precisa numa chamada só.
class ContextoEstudarAgora {
  const ContextoEstudarAgora({this.idAssuntoSugerido, this.sessaoEmAndamento});

  factory ContextoEstudarAgora.fromJson(Map<String, dynamic> json) {
    final emAndamento = json['sessao_em_andamento'] as Map<String, dynamic>?;
    return ContextoEstudarAgora(
      idAssuntoSugerido: json['id_assunto_sugerido'] as int?,
      sessaoEmAndamento: emAndamento == null
          ? null
          : Sessao.fromJson(emAndamento),
    );
  }

  /// Assunto da última sessão iniciada, para vir pré-selecionado. `null` no
  /// primeiro uso (ou se o assunto foi excluído).
  final int? idAssuntoSugerido;

  /// Sessão em andamento (agendada ou imediata). Enquanto existir, o Início
  /// mostra o cartão dela no lugar do botão.
  final Sessao? sessaoEmAndamento;

  Map<String, dynamic> toJson() => {
    'id_assunto_sugerido': idAssuntoSugerido,
    'sessao_em_andamento': sessaoEmAndamento?.toJson(),
  };
}
