import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_exception.dart';
import 'package:study_mind/core/theme/dificuldade.dart';
import 'package:study_mind/features/flashcards/data/flashcards_repository.dart';
import 'package:study_mind/features/flashcards/data/models/qualidade_revisao.dart';

import '../../helpers/fakes.dart';

({FlashcardsRepository repositorio, AdaptadorFalso adaptador}) _montar(
  Future<RespostaFalsa> Function(RequestOptions) servidor,
) {
  final adaptador = AdaptadorFalso(servidor);
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  return (
    repositorio: FlashcardsRepository(ApiClient(dio)),
    adaptador: adaptador,
  );
}

void main() {
  test('gerar envia a quantidade e espera 120 s (rota de IA)', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(201, [
        {
          'id': 1,
          'pergunta': 'P?',
          'resposta': 'R',
          'proxima_revisao': '2026-10-13',
        },
      ]),
    );

    final criados = await cenario.repositorio.gerar(
      materiaId: 2,
      assuntoId: 5,
      quantidade: 7,
    );

    final requisicao = cenario.adaptador.requisicoes.single;
    expect(requisicao.method, 'POST');
    expect(requisicao.path, '/materias/2/assuntos/5/flashcards/gerar');
    expect(requisicao.data, {'quantidade': 7, 'dificuldade': 'medio'});
    expect(requisicao.receiveTimeout, const Duration(seconds: 120));
    expect(ApiClient.timeoutIa, const Duration(seconds: 120));
    expect(criados.single.repeticoes, 0);
  });

  test('gerar envia o nível de dificuldade escolhido', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(201, [
        {
          'id': 1,
          'pergunta': 'P?',
          'resposta': 'R',
          'proxima_revisao': '2026-10-13',
          'dificuldade': 'dificil',
        },
      ]),
    );

    final criados = await cenario.repositorio.gerar(
      materiaId: 2,
      assuntoId: 5,
      quantidade: 3,
      dificuldade: Dificuldade.dificil,
    );

    expect(cenario.adaptador.requisicoes.single.data, {
      'quantidade': 3,
      'dificuldade': 'dificil',
    });
    expect(criados.single.dificuldade, Dificuldade.dificil);
  });

  test('listar usa o timeout padrão (não é rota de IA)', () async {
    final cenario = _montar((_) async => const RespostaFalsa(200, []));

    await cenario.repositorio.listar(materiaId: 2, assuntoId: 5);

    final requisicao = cenario.adaptador.requisicoes.single;
    expect(requisicao.path, '/materias/2/assuntos/5/flashcards');
    expect(requisicao.receiveTimeout, ApiClient.timeoutPadrao);
  });

  test('gerar com 502 vira ApiException com falhaDaIa', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(502, {
        'erro': 'Não foi possível gerar os flashcards: detalhe técnico',
      }),
    );

    await expectLater(
      cenario.repositorio.gerar(materiaId: 2, assuntoId: 5, quantidade: 3),
      throwsA(
        isA<ApiException>().having((e) => e.falhaDaIa, 'falhaDaIa', true),
      ),
    );
  });

  test('filaRevisao lê id_assunto de cada card', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(200, [
        {'id': 1, 'pergunta': 'P', 'resposta': 'R', 'id_assunto': 5},
        {'id': 2, 'pergunta': 'P', 'resposta': 'R', 'id_assunto': 8},
      ]),
    );

    final fila = await cenario.repositorio.filaRevisao();

    expect(cenario.adaptador.requisicoes.single.path, '/flashcards/revisao');
    expect(fila.map((c) => c.idAssunto), [5, 8]);
  });

  test('revisar envia qualidade SM-2 e tempo de resposta', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(200, {
        'id': 12,
        'repeticoes': 1,
        'intervalo_dias': 1,
        'fator_facilidade': 2.6,
        'proxima_revisao': '2026-10-14',
      }),
    );

    await cenario.repositorio.revisar(
      id: 12,
      qualidade: QualidadeRevisao.facil,
      tempoRespostaSegundos: 8,
    );
    await cenario.repositorio.revisar(
      id: 12,
      qualidade: QualidadeRevisao.naoLembrei,
    );

    final [comTempo, semTempo] = cenario.adaptador.requisicoes;
    expect(comTempo.path, '/flashcards/12/revisar');
    expect(comTempo.data, {'qualidade': 5, 'tempo_resposta_segundos': 8});
    expect(semTempo.data, {'qualidade': 0});
  });
}
