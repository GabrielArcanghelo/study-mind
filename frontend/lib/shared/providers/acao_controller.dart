import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Base dos controllers de ações de envio (salvar, excluir): expõe o estado
/// da última ação como `AsyncValue<void>` (carregando / erro / concluído).
///
/// É o mesmo padrão do login (`AsyncValue.guard` + `ref.mounted`), extraído
/// para não repetir a mesma lógica em cada controller de CRUD.
abstract class AcaoController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Roda [acao] e atualiza o estado. Devolve `true` se concluiu sem erro.
  @protected
  Future<bool> executar(Future<void> Function() acao) async {
    state = const AsyncLoading();
    final resultado = await AsyncValue.guard(acao);
    // A tela pode ter sido fechada enquanto esperávamos a resposta.
    if (!ref.mounted) return false;
    state = resultado;
    return !resultado.hasError;
  }
}
