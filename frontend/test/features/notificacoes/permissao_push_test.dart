import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/theme/tema_provider.dart';
import 'package:study_mind/features/notificacoes/data/cliente_fcm.dart';
import 'package:study_mind/features/notificacoes/data/dispositivos_repository.dart';
import 'package:study_mind/features/notificacoes/presentation/widgets/permissao_push.dart';
import 'package:study_mind/features/notificacoes/providers/notificacoes_provider.dart';

import '../../helpers/fakes.dart';
import 'provedor_falso.dart';

/// Monta [filho] com o provedor de push simulado e um servidor falso.
Future<void> _abrir(
  WidgetTester tester,
  ProvedorPushFalso provedor,
  Widget filho, {
  SharedPreferences? preferencias,
}) async {
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = AdaptadorFalso(
      (_) async => const RespostaFalsa(201, {'id': 1}),
    );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        provedorTokenPushProvider.overrideWithValue(provedor),
        dispositivosRepositoryProvider.overrideWithValue(
          DispositivosRepository(ApiClient(dio)),
        ),
        if (preferencias != null)
          sharedPreferencesProvider.overrideWithValue(preferencias),
      ],
      child: MaterialApp(home: Scaffold(body: filho)),
    ),
  );
  await tester.pumpAndSettle();
}

/// Botão que abre o convite, como acontece depois de agendar uma sessão.
class _BotaoConvite extends ConsumerWidget {
  const _BotaoConvite();

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton(
    onPressed: () => convidarParaLembretes(context, ref),
    child: const Text('agendou'),
  );
}

void main() {
  group('AvisoPermissaoPush', () {
    testWidgets('não perguntado: botão "Ativar" pede a permissão', (
      tester,
    ) async {
      final provedor = ProvedorPushFalso(
        permissaoAtual: PermissaoPush.naoPerguntada,
      );
      await _abrir(tester, provedor, const AvisoPermissaoPush());
      expect(provedor.vezesPedido, 0); // abrir a tela não pede nada

      await tester.tap(find.text('Ativar'));
      await tester.pumpAndSettle();

      expect(provedor.vezesPedido, 1);
      expect(find.text('Ativar'), findsNothing); // concedida: o aviso some
    });

    testWidgets('negada: orienta como reativar, sem botão', (tester) async {
      await _abrir(
        tester,
        ProvedorPushFalso(permissaoAtual: PermissaoPush.negada),
        const AvisoPermissaoPush(),
      );

      expect(find.text('Notificações bloqueadas'), findsOneWidget);
      expect(find.text(orientacaoReativarPush), findsOneWidget);
      expect(find.text('Ativar'), findsNothing);
    });

    testWidgets('concedida ou sem Firebase: não mostra nada', (tester) async {
      for (final permissao in [
        PermissaoPush.concedida,
        PermissaoPush.indisponivel,
      ]) {
        await _abrir(
          tester,
          ProvedorPushFalso(permissaoAtual: permissao),
          const AvisoPermissaoPush(),
        );

        expect(find.byType(FilledButton), findsNothing);
        expect(find.text('Notificações bloqueadas'), findsNothing);
      }
    });
  });

  group('LinhaNotificacoesAparelho', () {
    const linha = LinhaNotificacoesAparelho(espaco: EdgeInsets.zero);

    testWidgets('não perguntado: tocar pede a permissão', (tester) async {
      final provedor = ProvedorPushFalso(
        permissaoAtual: PermissaoPush.naoPerguntada,
      );
      await _abrir(tester, provedor, linha);

      await tester.tap(find.text('Notificações neste aparelho'));
      await tester.pumpAndSettle();

      expect(provedor.vezesPedido, 1);
      expect(find.text('Ativadas'), findsOneWidget);
    });

    testWidgets('negada: mostra a orientação e tocar não pede', (tester) async {
      final provedor = ProvedorPushFalso(permissaoAtual: PermissaoPush.negada);
      await _abrir(tester, provedor, linha);

      expect(find.textContaining('Bloqueadas.'), findsOneWidget);
      await tester.tap(find.text('Notificações neste aparelho'));
      await tester.pumpAndSettle();

      expect(provedor.vezesPedido, 0);
    });

    testWidgets('sem Firebase: a linha não aparece', (tester) async {
      await _abrir(
        tester,
        ProvedorPushFalso(permissaoAtual: PermissaoPush.indisponivel),
        linha,
      );

      expect(find.text('Notificações neste aparelho'), findsNothing);
    });
  });

  group('convidarParaLembretes', () {
    Future<SharedPreferences> preferencias() async {
      SharedPreferences.setMockInitialValues({});
      return SharedPreferences.getInstance();
    }

    testWidgets('"Agora não" não pede a permissão nem volta a perguntar', (
      tester,
    ) async {
      final provedor = ProvedorPushFalso(
        permissaoAtual: PermissaoPush.naoPerguntada,
      );
      await _abrir(
        tester,
        provedor,
        const _BotaoConvite(),
        preferencias: await preferencias(),
      );

      await tester.tap(find.text('agendou'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agora não'));
      await tester.pumpAndSettle();
      expect(provedor.vezesPedido, 0);

      await tester.tap(find.text('agendou'));
      await tester.pumpAndSettle();
      expect(find.text('Quer ser lembrado?'), findsNothing);
    });

    testWidgets('"Ativar lembretes" pede a permissão', (tester) async {
      final provedor = ProvedorPushFalso(
        permissaoAtual: PermissaoPush.naoPerguntada,
      );
      await _abrir(
        tester,
        provedor,
        const _BotaoConvite(),
        preferencias: await preferencias(),
      );

      await tester.tap(find.text('agendou'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ativar lembretes'));
      await tester.pumpAndSettle();

      expect(provedor.vezesPedido, 1);
    });

    testWidgets('com permissão já decidida, o convite não aparece', (
      tester,
    ) async {
      for (final permissao in [
        PermissaoPush.concedida,
        PermissaoPush.negada,
        PermissaoPush.indisponivel,
      ]) {
        await _abrir(
          tester,
          ProvedorPushFalso(permissaoAtual: permissao),
          const _BotaoConvite(),
          preferencias: await preferencias(),
        );

        await tester.tap(find.text('agendou'));
        await tester.pumpAndSettle();

        expect(find.text('Quer ser lembrado?'), findsNothing);
      }
    });
  });
}
