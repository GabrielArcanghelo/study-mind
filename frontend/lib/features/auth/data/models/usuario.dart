/// Espelha o objeto `usuario` devolvido por `/auth/login` e `/auth/registrar`:
/// `{"id": 1, "nome": "...", "email": "..."}`.
class Usuario {
  const Usuario({required this.id, required this.nome, required this.email});

  factory Usuario.fromJson(Map<String, dynamic> json) => Usuario(
    id: json['id'] as int,
    nome: json['nome'] as String,
    email: json['email'] as String,
  );

  final int id;
  final String nome;
  final String email;

  Map<String, dynamic> toJson() => {'id': id, 'nome': nome, 'email': email};

  /// Primeiro nome, para saudações ("Olá, Maria!").
  String get primeiroNome => nome.trim().split(RegExp(r'\s+')).first;
}
