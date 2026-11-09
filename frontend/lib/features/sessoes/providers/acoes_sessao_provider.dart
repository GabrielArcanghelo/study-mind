import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../shared/providers/acao_controller.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../data/models/sessao.dart';
import 'historico_provider.dart';
import 'sessoes_provider.dart';

/// Criar sessão (formulário em tela cheia).
final sessaoFormControllerProvider =
    NotifierProvider.autoDispose<SessaoFormController, AsyncValue<void>>(
      SessaoFormController.new,
    );

class SessaoFormController extends AcaoController {
  Future<bool> criar({
    required String titulo,
    required int idAssunto,
    required DateTime inicio,
    required Duration duracao,
  }) {
    return executar(() async {
      await ref
          .read(sessoesRepositoryProvider)
          .criar(
            titulo: titulo,
            idAssunto: idAssunto,
            inicio: inicio,
            fim: inicio.add(duracao),
          );
      if (ref.mounted) ref.invalidate(agendaProvider);
    });
  }
}

/// "Estudar agora" (folha aberta pelo Início).
final estudarAgoraControllerProvider =
    NotifierProvider.autoDispose<EstudarAgoraController, AsyncValue<void>>(
      EstudarAgoraController.new,
    );

class EstudarAgoraController extends AcaoController {
  /// Cria a sessão já em andamento e devolve-a (a tela navega para o timer),
  /// ou `null` se falhou. O erro fica no estado, como nos outros controllers.
  Future<Sessao?> iniciar(int idAssunto) async {
    Sessao? criada;
    await executar(() async {
      try {
        criada = await ref
            .read(sessoesRepositoryProvider)
            .estudarAgora(idAssunto);
      } finally {
        // Inclusive no 409: o Início passa a mostrar a sessão que já existia.
        if (ref.mounted) {
          ref
            ..invalidate(agendaProvider)
            ..invalidate(contextoEstudarAgoraProvider);
        }
      }
    });
    return criada;
  }
}

/// Iniciar, concluir e cancelar (tela da sessão).
final acoesSessaoControllerProvider =
    NotifierProvider.autoDispose<AcoesSessaoController, AsyncValue<void>>(
      AcoesSessaoController.new,
    );

class AcoesSessaoController extends AcaoController {
  Future<bool> iniciar(int id) =>
      _executarAcao(id, () => ref.read(sessoesRepositoryProvider).iniciar(id));

  /// Concluir conta como dia estudado no back-end (sequência). O dashboard é
  /// invalidado aqui, e não só ao tocar na aba Início: no navegador, os
  /// botões voltar/avançar trocam de aba sem passar pelo `ShellScreen`.
  Future<bool> concluir(int id) => _executarAcao(id, () async {
    await ref.read(sessoesRepositoryProvider).concluir(id);
    if (ref.mounted) ref.invalidate(dashboardProvider);
  });

  /// Cancelar uma sessão em andamento devolve para a meta e a sequência os
  /// flashcards e questões respondidos durante ela.
  Future<bool> cancelar(int id) => _executarAcao(id, () async {
    await ref.read(sessoesRepositoryProvider).cancelar(id);
    if (ref.mounted) ref.invalidate(dashboardProvider);
  });

  /// Depois de qualquer resposta, inclusive 404/409 (a sessão mudou em outro
  /// lugar, ex.: o job a marcou como perdida), recarrega a sessão e a agenda
  /// para a tela refletir o estado real do servidor.
  Future<bool> _executarAcao(int id, Future<void> Function() acao) {
    return executar(() async {
      try {
        await acao();
      } on ApiException catch (erro) {
        if (erro.statusCode == 404 || erro.statusCode == 409) _recarregar(id);
        rethrow;
      }
      _recarregar(id);
    });
  }

  void _recarregar(int id) {
    if (!ref.mounted) return;
    ref
      ..invalidate(sessaoProvider(id))
      ..invalidate(agendaProvider)
      // Concluir, cancelar ou perder muda o que o histórico mostra e soma.
      ..invalidate(historicoProvider)
      ..invalidate(contextoEstudarAgoraProvider);
  }
}
