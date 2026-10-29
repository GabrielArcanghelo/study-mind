import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/acao_controller.dart';
import '../data/models/sugestao_assunto.dart';
import 'materias_provider.dart';

/// Envia o PDF e recebe os assuntos sugeridos pela IA (Bloco 17).
final sugerirAssuntosPdfControllerProvider =
    NotifierProvider.autoDispose<
      SugerirAssuntosPdfController,
      AsyncValue<void>
    >(SugerirAssuntosPdfController.new);

class SugerirAssuntosPdfController extends AcaoController {
  /// Devolve as sugestões, ou `null` se deu erro (o erro fica no estado).
  Future<List<SugestaoAssunto>?> sugerir({
    required int materiaId,
    required List<int> bytes,
    required String nomeArquivo,
  }) async {
    List<SugestaoAssunto>? sugestoes;
    final concluiu = await executar(() async {
      sugestoes = await ref
          .read(materiasRepositoryProvider)
          .sugerirAssuntosDePdf(
            materiaId: materiaId,
            bytes: bytes,
            nomeArquivo: nomeArquivo,
          );
    });
    return concluiu ? sugestoes : null;
  }
}

/// Cria de uma vez os assuntos que o aluno confirmou na revisão.
final criarAssuntosEmLoteControllerProvider =
    NotifierProvider.autoDispose<
      CriarAssuntosEmLoteController,
      AsyncValue<void>
    >(CriarAssuntosEmLoteController.new);

class CriarAssuntosEmLoteController extends AcaoController {
  Future<bool> criar({
    required int materiaId,
    required List<SugestaoAssunto> assuntos,
  }) {
    return executar(() async {
      await ref
          .read(materiasRepositoryProvider)
          .criarAssuntosEmLote(materiaId: materiaId, assuntos: assuntos);
      if (ref.mounted) ref.invalidate(assuntosProvider(materiaId));
    });
  }
}
