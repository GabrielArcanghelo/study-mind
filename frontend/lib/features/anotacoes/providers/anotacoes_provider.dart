import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../shared/providers/acao_controller.dart';
import '../../materias/data/models/assunto.dart';
import '../data/anotacoes_repository.dart';
import '../data/models/anotacao.dart';

final anotacoesRepositoryProvider = Provider<AnotacoesRepository>(
  (ref) => AnotacoesRepository(ref.watch(apiClientProvider)),
);

// Sem retry automático (ver `materias_provider.dart`).
Duration? _semRetry(int tentativa, Object erro) => null;

/// Anotações (só resumos) de um assunto.
final listaAnotacoesProvider = FutureProvider.autoDispose
    .family<List<AnotacaoResumo>, AssuntoRef>(
      (ref, assunto) => ref
          .watch(anotacoesRepositoryProvider)
          .listar(materiaId: assunto.materiaId, assuntoId: assunto.assuntoId),
      retry: _semRetry,
    );

/// Anotação completa, para a tela de detalhe e de edição.
final anotacaoProvider = FutureProvider.autoDispose.family<Anotacao, int>(
  (ref, id) => ref.watch(anotacoesRepositoryProvider).buscar(id),
  retry: _semRetry,
);

/// Criar e editar anotação (formulário em tela cheia).
final anotacaoFormControllerProvider =
    NotifierProvider.autoDispose<AnotacaoFormController, AsyncValue<void>>(
      AnotacaoFormController.new,
    );

class AnotacaoFormController extends AcaoController {
  Future<bool> criar({
    required AssuntoRef assunto,
    required String titulo,
    required String conteudo,
  }) {
    return executar(() async {
      await ref
          .read(anotacoesRepositoryProvider)
          .criar(
            materiaId: assunto.materiaId,
            assuntoId: assunto.assuntoId,
            titulo: titulo,
            conteudo: conteudo,
          );
      if (ref.mounted) ref.invalidate(listaAnotacoesProvider(assunto));
    });
  }

  Future<bool> atualizar({
    required AssuntoRef assunto,
    required int id,
    required String titulo,
    required String conteudo,
  }) {
    return executar(() async {
      await ref
          .read(anotacoesRepositoryProvider)
          .atualizar(id: id, titulo: titulo, conteudo: conteudo);
      // A resposta do PUT é parcial: refazemos a busca do detalhe e da lista.
      if (ref.mounted) {
        ref.invalidate(anotacaoProvider(id));
        ref.invalidate(listaAnotacoesProvider(assunto));
      }
    });
  }
}

/// Excluir anotação (acionado pela lista e pelo detalhe).
final excluirAnotacaoControllerProvider =
    NotifierProvider.autoDispose<ExcluirAnotacaoController, AsyncValue<void>>(
      ExcluirAnotacaoController.new,
    );

class ExcluirAnotacaoController extends AcaoController {
  Future<bool> excluir({required AssuntoRef assunto, required int id}) {
    return executar(() async {
      try {
        await ref.read(anotacoesRepositoryProvider).excluir(id);
      } on ApiException catch (erro) {
        // 404: a anotação já não existe; recarregamos a lista para refletir.
        if (erro.statusCode == 404 && ref.mounted) {
          ref.invalidate(listaAnotacoesProvider(assunto));
        }
        rethrow;
      }
      if (ref.mounted) ref.invalidate(listaAnotacoesProvider(assunto));
    });
  }
}
