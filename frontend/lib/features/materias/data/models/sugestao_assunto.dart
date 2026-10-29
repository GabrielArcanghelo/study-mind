/// Assunto sugerido pela IA a partir de um PDF. Espelha cada item de
/// `POST /materias/<id>/assuntos/sugerir-pdf`: `{"nome", "descricao",
/// "ja_existe"}`. Nada disso está salvo: o aluno revisa antes de criar.
class SugestaoAssunto {
  const SugestaoAssunto({
    required this.nome,
    this.descricao,
    this.jaExiste = false,
  });

  factory SugestaoAssunto.fromJson(Map<String, dynamic> json) =>
      SugestaoAssunto(
        nome: json['nome'] as String,
        descricao: json['descricao'] as String?,
        jaExiste: json['ja_existe'] as bool? ?? false,
      );

  final String nome;
  final String? descricao;

  /// O nome já existe na matéria (ignorando maiúsculas, acentos e espaços).
  final bool jaExiste;

  /// Formato de cada item de `POST /materias/<id>/assuntos/lote`.
  Map<String, dynamic> toJsonLote() => {'nome': nome, 'descricao': descricao};
}
