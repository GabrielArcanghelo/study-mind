import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../shared/providers/acao_controller.dart';
import '../data/materias_repository.dart';
import '../data/models/assunto.dart';
import '../data/models/materia.dart';

final materiasRepositoryProvider = Provider<MateriasRepository>(
  (ref) => MateriasRepository(ref.watch(apiClientProvider)),
);

// Sem retry automático: o Riverpod 3 repete providers com erro por padrão, o
// que atrasaria a mensagem de erro e o botão "Tentar novamente".
Duration? _semRetry(int tentativa, Object erro) => null;

/// Lista de matérias do aluno.
final listaMateriasProvider = FutureProvider.autoDispose<List<Materia>>(
  (ref) => ref.watch(materiasRepositoryProvider).listarMaterias(),
  retry: _semRetry,
);

/// Uma matéria pelo id (usada no título da tela de assuntos, que precisa
/// funcionar também após recarregar a página no navegador).
final materiaProvider = FutureProvider.autoDispose.family<Materia, int>(
  (ref, id) => ref.watch(materiasRepositoryProvider).buscarMateria(id),
  retry: _semRetry,
);

/// Assuntos de uma matéria.
final assuntosProvider = FutureProvider.autoDispose.family<List<Assunto>, int>(
  (ref, materiaId) =>
      ref.watch(materiasRepositoryProvider).listarAssuntos(materiaId),
  retry: _semRetry,
);

/// Criar e editar matéria (formulário em diálogo).
final materiaFormControllerProvider =
    NotifierProvider.autoDispose<MateriaFormController, AsyncValue<void>>(
      MateriaFormController.new,
    );

class MateriaFormController extends AcaoController {
  /// Cria a matéria, ou edita quando [id] é informado.
  Future<bool> salvar({int? id, required String nome, String? cor}) {
    return executar(() async {
      final repositorio = ref.read(materiasRepositoryProvider);
      if (id == null) {
        await repositorio.criarMateria(nome: nome, cor: cor);
      } else {
        await repositorio.atualizarMateria(id: id, nome: nome, cor: cor);
        if (ref.mounted) ref.invalidate(materiaProvider(id));
      }
      if (ref.mounted) ref.invalidate(listaMateriasProvider);
    });
  }
}

/// Excluir matéria (acionado pela lista).
final excluirMateriaControllerProvider =
    NotifierProvider.autoDispose<ExcluirMateriaController, AsyncValue<void>>(
      ExcluirMateriaController.new,
    );

class ExcluirMateriaController extends AcaoController {
  Future<bool> excluir(int id) {
    return executar(() async {
      try {
        await ref.read(materiasRepositoryProvider).excluirMateria(id);
      } on ApiException catch (erro) {
        // 404: a matéria já não existe; recarregamos a lista para refletir.
        if (erro.statusCode == 404 && ref.mounted) {
          ref.invalidate(listaMateriasProvider);
        }
        rethrow;
      }
      if (ref.mounted) ref.invalidate(listaMateriasProvider);
    });
  }
}
