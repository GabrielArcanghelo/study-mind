import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/datas.dart';
import '../data/models/filtro_historico.dart';
import '../data/models/pagina_historico.dart';
import '../data/models/sessao.dart';
import 'sessoes_provider.dart';

// Sem retry automático (ver `materias_provider.dart`).
Duration? _semRetry(int tentativa, Object erro) => null;

/// Páginas já carregadas do histórico, mais o resumo do filtro inteiro.
class EstadoHistorico {
  const EstadoHistorico({
    required this.itens,
    required this.total,
    required this.tempoTotal,
    this.carregandoMais = false,
    this.erroAoCarregarMais,
  });

  final List<Sessao> itens;

  /// Sessões que atendem ao filtro (todas as páginas, não só as carregadas).
  final int total;

  /// Tempo estudado nas concluídas do filtro (todas as páginas).
  final Duration tempoTotal;

  final bool carregandoMais;

  /// Falha ao buscar a página seguinte. Os [itens] já carregados continuam
  /// na tela; só o botão "Carregar mais" mostra o erro.
  final Object? erroAoCarregarMais;

  bool get temMais => itens.length < total;

  EstadoHistorico copiarCom({
    List<Sessao>? itens,
    int? total,
    Duration? tempoTotal,
    bool? carregandoMais,
    Object? erroAoCarregarMais,
    bool limparErro = false,
  }) {
    return EstadoHistorico(
      itens: itens ?? this.itens,
      total: total ?? this.total,
      tempoTotal: tempoTotal ?? this.tempoTotal,
      carregandoMais: carregandoMais ?? this.carregandoMais,
      erroAoCarregarMais: limparErro
          ? null
          : (erroAoCarregarMais ?? this.erroAoCarregarMais),
    );
  }
}

/// Histórico de sessões para um [FiltroHistorico]. O filtro é o argumento da
/// `family`: cada combinação tem seu próprio estado e muda junto com a URL.
final historicoProvider = AsyncNotifierProvider.autoDispose
    .family<HistoricoController, EstadoHistorico, FiltroHistorico>(
      HistoricoController.new,
      retry: _semRetry,
    );

class HistoricoController extends AsyncNotifier<EstadoHistorico> {
  HistoricoController(this.filtro);

  final FiltroHistorico filtro;

  @override
  Future<EstadoHistorico> build() async {
    final pagina = await _buscar(offset: 0);
    return EstadoHistorico(
      itens: pagina.itens,
      total: pagina.total,
      tempoTotal: pagina.tempoTotal,
    );
  }

  Future<PaginaHistorico> _buscar({required int offset}) {
    final periodo = filtro.paraApi(DataCalendario.hojeDoAluno());
    return ref
        .read(sessoesRepositoryProvider)
        .historico(
          idMateria: filtro.materiaId,
          status: filtro.status,
          de: periodo.de,
          ate: periodo.ate,
          offset: offset,
        );
  }

  /// Anexa a próxima página. Em caso de erro, mantém o que já está na tela.
  Future<void> carregarMais() async {
    final atual = state.value;
    if (atual == null || atual.carregandoMais || !atual.temMais) return;

    state = AsyncData(atual.copiarCom(carregandoMais: true, limparErro: true));
    try {
      final pagina = await _buscar(offset: atual.itens.length);
      if (!ref.mounted) return;
      // O total pode ter mudado no servidor entre as páginas: usa o mais novo.
      state = AsyncData(
        atual.copiarCom(
          itens: [...atual.itens, ...pagina.itens],
          total: pagina.total,
          tempoTotal: pagina.tempoTotal,
          carregandoMais: false,
        ),
      );
    } on Object catch (erro) {
      if (!ref.mounted) return;
      state = AsyncData(
        atual.copiarCom(carregandoMais: false, erroAoCarregarMais: erro),
      );
    }
  }
}
