import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/theme/app_icones.dart';
import 'package:study_mind/shared/widgets/icone_em_quadrado.dart';
import 'package:study_mind/features/notificacoes/data/models/notificacao.dart';
import 'package:study_mind/features/notificacoes/data/notificacoes_repository.dart';
import 'package:study_mind/features/notificacoes/presentation/screens/notificacoes_screen.dart';
import 'package:study_mind/features/notificacoes/presentation/widgets/cartao_notificacao.dart';
import 'package:study_mind/features/notificacoes/presentation/widgets/sino_notificacoes.dart';
import 'package:study_mind/features/notificacoes/providers/notificacoes_provider.dart';

import '../../helpers/fakes.dart';

Notificacao _notificacao(int id, {bool lida = false, int? sessao}) =>
    Notificacao(
      id: id,
      tipo: TipoNotificacao.lembrete,
      titulo: 'Título $id',
      corpo: 'Corpo $id',
      status: 'enviada',
      idSessaoEstudo: sessao,
      agendadoPara: DateTime.utc(2026, 10, 14, 15, 30),
      lida: lida,
    );

/// Sobe a tela/sino com um servidor falso. [lista] é o JSON de
/// `GET /notificacoes`; `POST /notificacoes/lidas` responde `marcadas: 0`.
Widget _app(
  Widget filho,
  List<Map<String, dynamic>> lista,
  AdaptadorFalso adaptador,
) {
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  return ProviderScope(
    overrides: [
      notificacoesRepositoryProvider.overrideWithValue(
        NotificacoesRepository(ApiClient(dio)),
      ),
      intervaloNotificacoesProvider.overrideWithValue(null),
    ],
    child: MaterialApp(home: filho),
  );
}

Map<String, dynamic> _json(int id, {bool lida = false}) => {
  'id': id,
  'tipo': 'perdida',
  'titulo': 'Título $id',
  'corpo': 'Corpo $id',
  'status': 'enviada',
  'id_sessao_estudo': null,
  'agendado_para': '2026-10-14T15:30:00Z',
  'enviado_em': null,
  'lida': lida,
  'lida_em': null,
};

AdaptadorFalso _servidor(List<Map<String, dynamic>> lista) => AdaptadorFalso(
  (opcoes) async => opcoes.path == '/notificacoes/lidas'
      ? const RespostaFalsa(200, {'marcadas': 0})
      : RespostaFalsa(200, lista),
);

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('SinoNotificacoes.rotulo', () {
    test('mostra o número, e "50+" no teto da listagem', () {
      expect(SinoNotificacoes.rotulo(1), '1');
      expect(SinoNotificacoes.rotulo(49), '49');
      expect(SinoNotificacoes.rotulo(50), '50+');
    });
  });

  group('SinoNotificacoes', () {
    testWidgets('mostra o contador de não lidas', (tester) async {
      final lista = [_json(3), _json(2), _json(1, lida: true)];
      await tester.pumpWidget(
        _app(const Scaffold(body: SinoNotificacoes()), lista, _servidor(lista)),
      );
      await tester.pumpAndSettle();

      expect(find.text('2'), findsOneWidget);
      expect(find.byType(Badge), findsOneWidget);
    });

    testWidgets('sem não lidas, esconde o contador', (tester) async {
      final lista = [_json(1, lida: true)];
      await tester.pumpWidget(
        _app(const Scaffold(body: SinoNotificacoes()), lista, _servidor(lista)),
      );
      await tester.pumpAndSettle();

      final badge = tester.widget<Badge>(find.byType(Badge));
      expect(badge.isLabelVisible, isFalse);
    });
  });

  group('NotificacoesScreen', () {
    testWidgets('lista vazia mostra o estado vazio amigável', (tester) async {
      await tester.pumpWidget(
        _app(const NotificacoesScreen(), const [], _servidor(const [])),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nenhuma notificação ainda'), findsOneWidget);
    });

    testWidgets('exibe as notificações e marca só os ids exibidos', (
      tester,
    ) async {
      final lista = [_json(2), _json(1, lida: true)];
      final adaptador = _servidor(lista);
      await tester.pumpWidget(
        _app(const NotificacoesScreen(), lista, adaptador),
      );
      await tester.pumpAndSettle();

      expect(find.text('Título 2'), findsOneWidget);
      expect(find.text('Título 1'), findsOneWidget);
      // 15:30 UTC = 12:30 no horário do aluno.
      expect(find.textContaining('12:30'), findsNWidgets(2));

      final marcacoes = adaptador.requisicoes.where(
        (r) => r.path == '/notificacoes/lidas',
      );
      expect(marcacoes, hasLength(1));
      expect(marcacoes.single.data, {
        'ids': [2],
      });
    });

    testWidgets('aviso de meta é tocável; sem sessão e sem meta, não', (
      tester,
    ) async {
      final lista = [
        {..._json(2), 'tipo': 'meta_diaria', 'titulo': 'Meta'},
        {..._json(1), 'titulo': 'Perdida sem sessão'},
      ];
      await tester.pumpWidget(
        _app(const NotificacoesScreen(), lista, _servidor(lista)),
      );
      await tester.pumpAndSettle();

      ListTile cartao(String titulo) => tester.widget<ListTile>(
        find.ancestor(of: find.text(titulo), matching: find.byType(ListTile)),
      );
      expect(cartao('Meta').onTap, isNotNull);
      expect(cartao('Perdida sem sessão').onTap, isNull);
    });

    testWidgets('erro mostra a mensagem e "Tentar novamente"', (tester) async {
      final adaptador = AdaptadorFalso(
        (_) async => const RespostaFalsa(500, {'erro': 'Erro interno.'}),
      );
      await tester.pumpWidget(
        _app(const NotificacoesScreen(), const [], adaptador),
      );
      await tester.pumpAndSettle();

      expect(find.text('Erro interno.'), findsOneWidget);
      expect(find.text('Tentar novamente'), findsOneWidget);
    });
  });

  group('visualDaNotificacao', () {
    test('avisos de meta usam o alvo verde, como o diálogo de metas', () {
      for (final tipo in [
        TipoNotificacao.metaDiaria,
        TipoNotificacao.metaSemanal,
      ]) {
        final visual = visualDaNotificacao(tipo);
        expect(visual.icone, AppIcones.metas);
        expect(visual.tom, TomFuncao.sucesso);
      }
    });
  });

  group('CartaoNotificacao', () {
    testWidgets('nova fica em destaque; tocar chama o callback', (
      tester,
    ) async {
      var tocou = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CartaoNotificacao(
              notificacao: _notificacao(1, sessao: 9),
              nova: true,
              aoTocar: () => tocou = true,
            ),
          ),
        ),
      );

      final titulo = tester.widget<Text>(find.text('Título 1'));
      expect(titulo.style?.fontWeight, FontWeight.bold);

      await tester.tap(find.byType(ListTile));
      expect(tocou, isTrue);
    });

    testWidgets('sem sessão, não há ação ao tocar', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: CartaoNotificacao(notificacao: _notificacao(1))),
        ),
      );

      expect(tester.widget<ListTile>(find.byType(ListTile)).onTap, isNull);
    });
  });
}
