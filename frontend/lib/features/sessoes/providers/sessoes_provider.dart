import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/utils/datas.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../data/models/contexto_estudar_agora.dart';
import '../data/models/sessao.dart';
import '../data/sessoes_repository.dart';

final sessoesRepositoryProvider = Provider<SessoesRepository>(
  (ref) => SessoesRepository(ref.watch(apiClientProvider)),
);

// Sem retry automático (ver `materias_provider.dart`).
Duration? _semRetry(int tentativa, Object erro) => null;

/// Quantos dias para trás a aba "Próximas" busca. Uma sessão que começou ontem
/// à noite e termina hoje ainda pode ser iniciada; o que ficou para trás é
/// histórico (aba "Histórico", `historicoProvider`).
const diasDeAntecedenciaDaAgenda = 1;

/// Sessões da aba "Próximas": de [diasDeAntecedenciaDaAgenda] dia atrás em
/// diante, mais qualquer sessão em andamento, mesmo que tenha começado antes
/// disso. Ela impede iniciar outra, então nunca pode sumir da tela.
final agendaProvider = FutureProvider.autoDispose<List<Sessao>>((ref) async {
  final repositorio = ref.watch(sessoesRepositoryProvider);
  final de = DataCalendario.hojeDoAluno()
      .somarDias(-diasDeAntecedenciaDaAgenda)
      .inicioNoAluno();
  final (recentes, emAndamento) = await (
    repositorio.listar(de: de),
    repositorio.listar(status: StatusSessao.emAndamento),
  ).wait;

  final porId = {
    for (final sessao in [...emAndamento, ...recentes]) sessao.id: sessao,
  };
  return porId.values.toList()
    ..sort((a, b) => a.inicioPrevisto.compareTo(b.inicioPrevisto));
}, retry: _semRetry);

/// Uma sessão pelo id. É a fonte do timer: depois de recarregar a página, o
/// tempo restante é recalculado a partir do `iniciada_em` que vem daqui.
final sessaoProvider = FutureProvider.autoDispose.family<Sessao, int>(
  (ref, id) => ref.watch(sessoesRepositoryProvider).buscar(id),
  retry: _semRetry,
);

/// Assunto sugerido e sessão em andamento, para o botão "Estudar agora".
final contextoEstudarAgoraProvider =
    FutureProvider.autoDispose<ContextoEstudarAgora>(
      (ref) => ref.watch(sessoesRepositoryProvider).contextoEstudarAgora(),
      retry: _semRetry,
    );

/// Assunto de uma sessão, com a matéria a que pertence.
typedef AssuntoDoCatalogo = ({
  int materiaId,
  String materiaNome,
  String? materiaCor,
  int assuntoId,
  String assuntoNome,
});

/// Matéria com a lista dos seus assuntos (pode ser vazia).
typedef MateriaDoCatalogo = ({
  int id,
  String nome,
  String? cor,
  List<AssuntoDoCatalogo> assuntos,
});

/// Matérias com seus assuntos, para o formulário e para mostrar a matéria
/// de cada sessão (a sessão só guarda `id_assunto`).
class CatalogoAssuntos {
  const CatalogoAssuntos(this.materias);

  final List<MateriaDoCatalogo> materias;

  AssuntoDoCatalogo? assunto(int? id) {
    if (id == null) return null;
    for (final materia in materias) {
      for (final assunto in materia.assuntos) {
        if (assunto.assuntoId == id) return assunto;
      }
    }
    return null;
  }
}

/// Vem de **uma** chamada a `GET /dashboard`, que já traz todas as matérias
/// com todos os assuntos (`id`, `nome`). Pelas rotas de matérias seriam
/// 1 + N requisições (uma por matéria).
final catalogoAssuntosProvider = FutureProvider.autoDispose<CatalogoAssuntos>((
  ref,
) async {
  final dashboard = await ref.watch(dashboardRepositoryProvider).obter();
  return CatalogoAssuntos([
    for (final materia in dashboard.materias)
      (
        id: materia.id,
        nome: materia.nome,
        cor: materia.cor,
        assuntos: [
          for (final assunto in materia.assuntos)
            (
              materiaId: materia.id,
              materiaNome: materia.nome,
              materiaCor: materia.cor,
              assuntoId: assunto.id,
              assuntoNome: assunto.nome,
            ),
        ],
      ),
  ]);
}, retry: _semRetry);
