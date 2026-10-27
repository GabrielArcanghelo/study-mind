import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../data/desempenho_repository.dart';
import '../data/models/desempenho.dart';
import '../data/models/filtro_desempenho.dart';

final desempenhoRepositoryProvider = Provider<DesempenhoRepository>(
  (ref) => DesempenhoRepository(ref.watch(apiClientProvider)),
);

// Sem retry automático (ver `materias_provider.dart`).
Duration? _semRetry(int tentativa, Object erro) => null;

/// Desempenho para um filtro. Cada combinação de filtros (vinda da URL) é
/// um argumento diferente da `family`.
final desempenhoProvider = FutureProvider.autoDispose
    .family<Desempenho, FiltroDesempenho>(
      (ref, filtro) => ref.watch(desempenhoRepositoryProvider).obter(filtro),
      retry: _semRetry,
    );
