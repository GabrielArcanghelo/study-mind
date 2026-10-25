import '../../../../core/utils/datas.dart';

/// Conversa do chat, como vem de `GET /chat/conversas` e `POST /chat/conversas`:
/// `{"id", "titulo", "id_assunto", "atualizado_em"}`.
///
/// Com `idAssunto`, os questionários gerados na conversa ficam **salvos** nesse
/// assunto (e o chat devolve o id para o app abri-los).
class Conversa {
  const Conversa({
    required this.id,
    this.titulo,
    this.idAssunto,
    this.atualizadoEm,
  });

  factory Conversa.fromJson(Map<String, dynamic> json) => Conversa(
    id: json['id'] as int,
    titulo: json['titulo'] as String?,
    idAssunto: json['id_assunto'] as int?,
    atualizadoEm: Datas.lerDaApi(json['atualizado_em']),
  );

  final int id;
  final String? titulo;
  final int? idAssunto;
  final DateTime? atualizadoEm;

  bool get ligadaAAssunto => idAssunto != null;
}
