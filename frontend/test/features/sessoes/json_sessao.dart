/// Formato real de `_serializar` (backend/app/routes/sessoes.py), usado
/// pelos testes de model e de repository.
Map<String, dynamic> jsonSessao({
  String status = 'em_andamento',
  Object? iniciadaEm = '2026-10-13T17:30:12.345678Z',
  Object? concluidaEm,
  Object? idAssunto = 7,
  bool imediata = false,
}) =>
    {
      'id': 12,
      'titulo': 'Cálculo — Limites',
      'id_assunto': idAssunto,
      'tipo_sessao': 'livre',
      'imediata': imediata,
      'inicio_previsto': '2026-10-13T17:00:00Z',
      'fim_previsto': '2026-10-13T18:00:00Z',
      'duracao_segundos': 3600,
      'status': status,
      'iniciada_em': iniciadaEm,
      'concluida_em': concluidaEm,
    };
