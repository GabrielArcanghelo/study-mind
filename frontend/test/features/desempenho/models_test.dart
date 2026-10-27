import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/utils/datas.dart';
import 'package:study_mind/features/desempenho/data/desempenho_repository.dart';
import 'package:study_mind/features/desempenho/data/models/desempenho.dart';
import 'package:study_mind/features/desempenho/data/models/filtro_desempenho.dart';

import '../../helpers/fakes.dart';
import 'exemplo_desempenho.dart';

void main() {
  group('Desempenho.fromJson', () {
    test('lê faixas, semanas e o geral', () {
      final desempenho = Desempenho.fromJson(
        desempenhoJson(
          taxasPorFaixa: {'ate_10': 80, '10_a_30': 62.5},
          semanas: [(null, null), (75, 9.5)],
          total: 25,
          excluidas: 3,
          taxaGeral: 72,
          medianaGeral: 12,
        ),
      );

      expect(desempenho.inicio, const DataCalendario(2026, 10, 5));
      expect(desempenho.fim, const DataCalendario(2026, 10, 28));
      expect(desempenho.minimoRespostas, 5);
      expect(desempenho.totalRespostas, 25);
      expect(desempenho.excluidasSemTempo, 3);
      expect(desempenho.vazio, isFalse);
      expect(desempenho.geral.taxaAcerto, 72.0); // int no JSON vira double
      expect(desempenho.medianaGeralSegundos, 12.0);

      expect(desempenho.faixas.map((f) => f.faixa), FaixaTempo.values);
      expect(desempenho.faixas.first.resumo.taxaAcerto, 80.0);
      expect(desempenho.faixas.first.resumo.total, 10);

      final semana = desempenho.semanas[1];
      expect(semana.inicio, const DataCalendario(2026, 10, 12));
      expect(semana.resumo.taxaAcerto, 75.0);
      expect(semana.medianaSegundos, 9.5);
    });

    test('poucos dados chegam como null, com o total preservado', () {
      final desempenho = Desempenho.fromJson(desempenhoJson(total: 2));
      final faixa = desempenho.faixas.last.resumo;
      expect(faixa.poucosDados, isTrue);
      expect(faixa.taxaAcerto, isNull);
      expect(faixa.total, 2);
      expect(desempenho.semanas.first.medianaSegundos, isNull);
    });

    test('sem respostas com tempo é vazio', () {
      expect(Desempenho.fromJson(desempenhoJson()).vazio, isTrue);
    });

    test('ResumoAcerto ida e volta', () {
      const json = {
        'total': 7,
        'acertos': 5,
        'taxa_acerto': 71.4,
        'poucos_dados': false,
      };
      expect(ResumoAcerto.fromJson(json).toJson(), json);
    });
  });

  group('FiltroDesempenho', () {
    test('sem parâmetros: 8 semanas e tudo', () {
      final filtro = FiltroDesempenho.daQuery(const {});
      expect(filtro, const FiltroDesempenho());
      expect(filtro.temFiltrosAtivos, isFalse);
      expect(filtro.paraQuery(), isEmpty);
    });

    test('ida e volta pela URL', () {
      const filtro = FiltroDesempenho(
        semanas: 12,
        materiaId: 3,
        tipo: TipoResposta.flashcards,
        dificuldade: FiltroDificuldade.naoInformada,
      );
      final query = filtro.paraQuery();
      expect(query, {
        'semanas': '12',
        'materia': '3',
        'tipo': 'flashcards',
        'dificuldade': 'nao_informada',
      });
      expect(FiltroDesempenho.daQuery(query), filtro);
      expect(filtro.temFiltrosAtivos, isTrue);
    });

    test('valores inválidos voltam ao padrão', () {
      final filtro = FiltroDesempenho.daQuery(const {
        'semanas': '5',
        'materia': '-2',
        'tipo': 'anotacoes',
        'dificuldade': 'Facil',
      });
      expect(filtro, const FiltroDesempenho());
    });

    test('copiarCom troca e limpa campos', () {
      const filtro = FiltroDesempenho(
        materiaId: 3,
        tipo: TipoResposta.questoes,
        dificuldade: FiltroDificuldade.dificil,
      );
      expect(
        filtro.copiarCom(semanas: 4, semTipo: true),
        const FiltroDesempenho(
          semanas: 4,
          materiaId: 3,
          dificuldade: FiltroDificuldade.dificil,
        ),
      );
      expect(
        filtro.copiarCom(semMateria: true, semDificuldade: true).paraQuery(),
        {'tipo': 'questoes'},
      );
    });

    test('rótulos da dificuldade seguem o Bloco 15', () {
      expect(FiltroDificuldade.medio.rotulo, 'Médio');
      expect(FiltroDificuldade.naoInformada.rotulo, 'Não informada');
    });
  });

  test('repositório envia os filtros na query de GET /desempenho', () async {
    final adaptador = AdaptadorFalso(
      (_) async => RespostaFalsa(200, desempenhoJson()),
    );
    final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
      ..httpClientAdapter = adaptador;

    await DesempenhoRepository(ApiClient(dio)).obter(
      const FiltroDesempenho(
        semanas: 4,
        tipo: TipoResposta.questoes,
        dificuldade: FiltroDificuldade.facil,
      ),
    );

    final requisicao = adaptador.requisicoes.single;
    expect((requisicao.method, requisicao.path), ('GET', '/desempenho'));
    expect(requisicao.queryParameters, {
      'semanas': '4',
      'tipo': 'questoes',
      'dificuldade': 'facil',
    });
  });
}
