import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../data/dispositivos_repository.dart';
import '../data/models/notificacao.dart';
import '../data/notificacoes_repository.dart';
import '../data/registro_dispositivo.dart';

final notificacoesRepositoryProvider = Provider<NotificacoesRepository>(
  (ref) => NotificacoesRepository(ref.watch(apiClientProvider)),
);

final dispositivosRepositoryProvider = Provider<DispositivosRepository>(
  (ref) => DispositivosRepository(ref.watch(apiClientProvider)),
);

/// Troque por uma implementação com `firebase_messaging` na etapa do FCM.
final provedorTokenPushProvider = Provider<ProvedorTokenPush>(
  (ref) => const ProvedorTokenPushNulo(),
);

final registroDispositivoProvider = Provider<RegistroDispositivo>(
  (ref) => RegistroDispositivo(
    repositorio: ref.watch(dispositivosRepositoryProvider),
    provedor: ref.watch(provedorTokenPushProvider),
  ),
);

/// De quanto em quanto tempo a lista se atualiza sozinha. Os jobs do
/// back-end rodam a cada minuto, então menos que isso não traria nada novo.
/// `null` desliga (usado nos testes).
final intervaloNotificacoesProvider = Provider<Duration?>(
  (ref) => const Duration(seconds: 60),
);

// Sem retry automático (ver `materias_provider.dart`).
Duration? _semRetry(int tentativa, Object erro) => null;

/// Notificações do aluno (as 50 mais recentes), com "lida" vinda do servidor.
///
/// Agenda a própria recarga: quando o timer dispara, o provider se invalida
/// e é reconstruído (e agenda o próximo). Fica vivo enquanto o sino do Início
/// estiver na tela; ao ser descartado, o timer é cancelado.
final listaNotificacoesProvider = FutureProvider.autoDispose<List<Notificacao>>(
  (ref) {
    final intervalo = ref.watch(intervaloNotificacoesProvider);
    if (intervalo != null) {
      final timer = Timer(intervalo, ref.invalidateSelf);
      ref.onDispose(timer.cancel);
    }
    return ref.watch(notificacoesRepositoryProvider).listar();
  },
  retry: _semRetry,
);

/// Quantas notificações não lidas há na última listagem (0 enquanto carrega
/// ou se deu erro: o sino nunca mostra um número inventado).
final contadorNaoLidasProvider = Provider.autoDispose<int>((ref) {
  final lista = ref.watch(listaNotificacoesProvider).value;
  if (lista == null) return 0;
  return lista.where((notificacao) => !notificacao.lida).length;
});

/// Marcação como lida das notificações que a tela exibiu.
///
/// Sem `autoDispose` de propósito: a tela só faz `ref.read(...notifier)`,
/// sem ouvir o provider, e um provider autoDispose seria descartado durante
/// o `await` da requisição, o que impediria de recarregar a lista depois.
final marcarLidasControllerProvider =
    NotifierProvider<MarcarLidasController, void>(MarcarLidasController.new);

class MarcarLidasController extends Notifier<void> {
  /// Ids em andamento ou já marcados com sucesso nesta sessão. Impede o
  /// reenvio e, principalmente, um laço marcar → recarregar → marcar caso o
  /// servidor continue devolvendo algum id como não lido.
  final _enviados = <int>{};

  @override
  void build() {}

  /// Marca como lidas as notificações **exibidas** e ainda não lidas.
  /// Devolve `true` se ao menos uma foi marcada.
  ///
  /// Falhar não é grave: o contador continua certo (vem do servidor) e a
  /// próxima visita tenta de novo. Por isso o erro não sobe para a tela.
  Future<bool> marcarExibidas(Iterable<Notificacao> exibidas) async {
    final ids = [
      for (final notificacao in exibidas)
        if (!notificacao.lida && !_enviados.contains(notificacao.id))
          notificacao.id,
    ];
    if (ids.isEmpty) return false;

    _enviados.addAll(ids);
    try {
      final marcadas = await ref
          .read(notificacoesRepositoryProvider)
          .marcarComoLidas(ids);
      if (ref.mounted) ref.invalidate(listaNotificacoesProvider);
      return marcadas > 0;
    } on Object {
      // Libera os ids para uma nova tentativa na próxima visita.
      _enviados.removeAll(ids);
      return false;
    }
  }
}
