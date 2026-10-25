import 'package:dio/dio.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/utils/datas.dart';
import 'package:study_mind/features/sessoes/data/sessoes_repository.dart';
import 'package:study_mind/features/sessoes/providers/sessoes_provider.dart';

import '../../helpers/fakes.dart';
import 'json_sessao.dart';

/// JSON de uma sessão imediata ("Estudar agora") iniciada há [iniciadaHa],
/// com o teto de 4 h. Usa o relógio real, porque o `ComRelogio` dos widgets
/// lê `DateTime.now()`.
Map<String, dynamic> jsonImediata({
  required Duration iniciadaHa,
  String status = 'em_andamento',
}) {
  final inicio = DateTime.now().toUtc().subtract(iniciadaHa);
  return {
    ...jsonSessao(status: status, imediata: true),
    'titulo': 'Matemática: Frações',
    'inicio_previsto': Datas.paraApi(inicio),
    'fim_previsto': Datas.paraApi(inicio.add(const Duration(hours: 4))),
    'duracao_segundos': 4 * 3600,
    'iniciada_em': Datas.paraApi(inicio),
  };
}

/// Repositório ligado a um servidor falso.
SessoesRepository repositorioFalso(AdaptadorFalso adaptador) {
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  return SessoesRepository(ApiClient(dio));
}

/// Matemática (Frações, Equações), História (Brasil Colônia) e Física, sem
/// assuntos.
const catalogoDeTeste = CatalogoAssuntos([
  (
    id: 1,
    nome: 'Matemática',
    cor: null,
    assuntos: [
      (
        materiaId: 1,
        materiaNome: 'Matemática',
        materiaCor: null,
        assuntoId: 7,
        assuntoNome: 'Frações',
      ),
      (
        materiaId: 1,
        materiaNome: 'Matemática',
        materiaCor: null,
        assuntoId: 8,
        assuntoNome: 'Equações',
      ),
    ],
  ),
  (
    id: 2,
    nome: 'História',
    cor: null,
    assuntos: [
      (
        materiaId: 2,
        materiaNome: 'História',
        materiaCor: null,
        assuntoId: 9,
        assuntoNome: 'Brasil Colônia',
      ),
    ],
  ),
  (id: 3, nome: 'Física', cor: null, assuntos: []),
]);
