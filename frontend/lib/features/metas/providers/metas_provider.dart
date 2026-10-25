import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../shared/providers/acao_controller.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../data/metas_repository.dart';

final metasRepositoryProvider = Provider<MetasRepository>(
  (ref) => MetasRepository(ref.watch(apiClientProvider)),
);

/// Salvar as metas (diálogo de definir/editar).
final metasControllerProvider =
    NotifierProvider.autoDispose<MetasController, AsyncValue<void>>(
      MetasController.new,
    );

class MetasController extends AcaoController {
  /// `null` em uma das metas a remove. O dashboard é recarregado para o
  /// cartão do Início mostrar os percentuais com as metas novas.
  Future<bool> salvar({required int? diaria, required int? semanal}) {
    return executar(() async {
      await ref
          .read(metasRepositoryProvider)
          .salvar(diaria: diaria, semanal: semanal);
      if (ref.mounted) ref.invalidate(dashboardProvider);
    });
  }
}
