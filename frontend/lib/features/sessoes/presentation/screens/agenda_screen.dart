import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../../perfil/presentation/widgets/botao_perfil.dart';
import '../../data/models/filtro_historico.dart';
import '../widgets/aba_historico.dart';
import '../widgets/aba_proximas.dart';

/// Aba Agenda, com duas abas internas: **Próximas** (em andamento e
/// agendadas) e **Histórico** (sessões passadas, com filtros).
///
/// A aba e os filtros vivem na URL (`?aba=historico&materia=...`), então a
/// tela se reconstrói igual após recarregar a página no navegador.
class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key, this.abaHistorico, this.filtro});

  /// `true`/`false` conforme a URL. `null` quando uma rota filha (ex.: a
  /// sessão aberta) está por cima: a tela por baixo não deve trocar de aba
  /// nem perder os filtros.
  final bool? abaHistorico;
  final FiltroHistorico? filtro;

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen>
    with SingleTickerProviderStateMixin {
  static const _indiceProximas = 0;
  static const _indiceHistorico = 1;

  late final TabController _abas = TabController(
    length: 2,
    initialIndex: widget.abaHistorico == true
        ? _indiceHistorico
        : _indiceProximas,
    vsync: this,
  )..addListener(_aoTrocarAba);

  late FiltroHistorico _filtro = widget.filtro ?? const FiltroHistorico();

  /// Grava a aba na URL, para que recarregar o navegador volte nela.
  void _aoTrocarAba() {
    if (_abas.indexIsChanging) return;
    // Mexe também no FAB (só aparece em "Próximas").
    setState(() {});
    context.go(
      _abas.index == _indiceHistorico
          ? Rotas.historico(_filtro.paraQuery())
          : Rotas.agenda,
    );
  }

  @override
  void didUpdateWidget(AgendaScreen antigo) {
    super.didUpdateWidget(antigo);
    final filtro = widget.filtro;
    if (filtro != null) _filtro = filtro;

    final indice = switch (widget.abaHistorico) {
      true => _indiceHistorico,
      false => _indiceProximas,
      null => _abas.index,
    };
    if (indice != _abas.index) {
      // A URL mudou por fora (ex.: voltar no navegador): acompanha a aba.
      // Sem o listener: estamos no meio de um build, e a URL já está certa.
      _abas
        ..removeListener(_aoTrocarAba)
        ..index = indice
        ..addListener(_aoTrocarAba);
    }
  }

  @override
  void dispose() {
    _abas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda'),
        actions: const [BotaoPerfil()],
        bottom: TabBar(
          controller: _abas,
          tabs: const [
            Tab(icon: Icon(Icons.event_outlined), text: 'Próximas'),
            Tab(icon: Icon(Icons.history), text: 'Histórico'),
          ],
        ),
      ),
      floatingActionButton: _abas.index == _indiceProximas
          ? FloatingActionButton.extended(
              onPressed: () => context.go(Rotas.novaSessao),
              icon: const Icon(Icons.add),
              label: const Text('Agendar'),
            )
          : null,
      body: TabBarView(
        controller: _abas,
        children: [
          const AbaProximas(),
          AbaHistorico(filtro: _filtro),
        ],
      ),
    );
  }
}
