import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../shared/providers/acao_controller.dart';
import 'materias_provider.dart';

/// Criar e editar assunto (formulário em diálogo).
final assuntoFormControllerProvider =
    NotifierProvider.autoDispose<AssuntoFormController, AsyncValue<void>>(
      AssuntoFormController.new,
    );

class AssuntoFormController extends AcaoController {
  /// Cria o assunto, ou edita quando [id] é informado.
  Future<bool> salvar({
    required int materiaId,
    int? id,
    required String nome,
    String? descricao,
  }) {
    return executar(() async {
      final repositorio = ref.read(materiasRepositoryProvider);
      if (id == null) {
        await repositorio.criarAssunto(
          materiaId: materiaId,
          nome: nome,
          descricao: descricao,
        );
      } else {
        await repositorio.atualizarAssunto(
          materiaId: materiaId,
          id: id,
          nome: nome,
          descricao: descricao,
        );
      }
      if (ref.mounted) ref.invalidate(assuntosProvider(materiaId));
    });
  }
}

/// Excluir assunto (acionado pela lista de assuntos).
final excluirAssuntoControllerProvider =
    NotifierProvider.autoDispose<ExcluirAssuntoController, AsyncValue<void>>(
      ExcluirAssuntoController.new,
    );

class ExcluirAssuntoController extends AcaoController {
  Future<bool> excluir({required int materiaId, required int id}) {
    return executar(() async {
      try {
        await ref
            .read(materiasRepositoryProvider)
            .excluirAssunto(materiaId: materiaId, id: id);
      } on ApiException catch (erro) {
        // 404: o assunto já não existe; recarregamos a lista para refletir.
        if (erro.statusCode == 404 && ref.mounted) {
          ref.invalidate(assuntosProvider(materiaId));
        }
        rethrow;
      }
      if (ref.mounted) ref.invalidate(assuntosProvider(materiaId));
    });
  }
}
