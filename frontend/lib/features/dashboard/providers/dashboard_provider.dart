import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../data/dashboard_repository.dart';
import '../data/models/dominio.dart';
import '../data/ordenacao_dominio.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => DashboardRepository(ref.watch(apiClientProvider)),
);

// Sem retry automático (ver `materias_provider.dart`).
Duration? _semRetry(int tentativa, Object erro) => null;

/// Dashboard já ordenado (pior domínio primeiro; ver [ordenarDashboard]).
///
/// É recarregado sempre que o aluno entra na aba Início (ver `ShellScreen`)
/// e ao puxar para atualizar.
final dashboardProvider = FutureProvider.autoDispose<Dashboard>((ref) async {
  final dashboard = await ref.watch(dashboardRepositoryProvider).obter();
  return ordenarDashboard(dashboard);
}, retry: _semRetry);
