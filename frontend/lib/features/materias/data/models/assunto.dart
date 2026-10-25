/// Identifica um assunto nas rotas aninhadas
/// (`/materias/<materiaId>/assuntos/<assuntoId>/...`). Records têm igualdade
/// por valor, então servem como argumento de `family` nos providers de
/// anotações, flashcards e questionários.
typedef AssuntoRef = ({int materiaId, int assuntoId});

/// Espelha o objeto devolvido por `/materias/<id>/assuntos`:
/// `{"id", "nome", "descricao"}`. O back-end não devolve `materias_id`.
class Assunto {
  const Assunto({required this.id, required this.nome, this.descricao});

  factory Assunto.fromJson(Map<String, dynamic> json) => Assunto(
    id: json['id'] as int,
    nome: json['nome'] as String,
    descricao: json['descricao'] as String?,
  );

  final int id;
  final String nome;
  final String? descricao;

  Map<String, dynamic> toJson() => {
    'id': id,
    'nome': nome,
    'descricao': descricao,
  };
}
