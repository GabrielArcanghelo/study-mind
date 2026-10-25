/// Espelha o objeto devolvido por `/materias`: `{"id", "nome", "cor"}`.
///
/// `cor` é opcional, no formato `#RRGGBB` (coluna de 7 caracteres).
class Materia {
  const Materia({required this.id, required this.nome, this.cor});

  factory Materia.fromJson(Map<String, dynamic> json) => Materia(
    id: json['id'] as int,
    nome: json['nome'] as String,
    cor: json['cor'] as String?,
  );

  final int id;
  final String nome;
  final String? cor;

  Map<String, dynamic> toJson() => {'id': id, 'nome': nome, 'cor': cor};
}
