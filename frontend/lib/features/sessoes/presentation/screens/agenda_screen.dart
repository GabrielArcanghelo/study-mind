import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../../perfil/presentation/widgets/botao_perfil.dart';
import '../../data/models/filtro_historico.dart';
import '../widgets/aba_historico.dart';
import '../widgets/aba_proximas.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../shared/widgets/cabecalho_tela.dart';
import '../../../../shared/widgets/fab_estendido.dart';
import '../../../../shared/widgets/seletor_abas.dart';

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
    final celular = MediaQuery.sizeOf(context).width < 600;
    return Scaffold(
      floatingActionButton: _abas.index == _indiceProximas
          ? FabEstendido(
              aoPressionar: () => context.go(Rotas.novaSessao),
              icone: AppIcones.adicionar,
              rotulo: 'Agendar',
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            Center(
              child: ConstrainedBox(
                // No navegador o histórico usa a largura toda (filtros + lista).
                constraints: BoxConstraints(maxWidth: celular ? 760 : 1180),
                child: Column(
                  children: [
                    TituloAba(
                      titulo: 'Agenda',
                      acoes: [if (celular) const BotaoPerfil()],
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: celular ? double.infinity : 440,
                        ),
                        child: SeletorAbas(
                          controller: _abas,
                          abas: const ['Próximas', 'Histórico'],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _abas,
                children: [
                  const AbaProximas(),
                  AbaHistorico(filtro: _filtro),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
