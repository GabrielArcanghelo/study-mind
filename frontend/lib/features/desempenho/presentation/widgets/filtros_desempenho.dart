import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/paleta_materias.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/folha_inferior.dart';
import '../../../materias/data/models/materia.dart';
import '../../../sessoes/presentation/widgets/folha_filtros_historico.dart'
    show ChipFiltro;
import '../../data/models/filtro_desempenho.dart';

/// Barra de filtros: o período (4, 8 ou 12 semanas) fica sempre à vista,
/// porque é o filtro mais usado; matéria, tipo e dificuldade ficam na folha
/// inferior aberta por "Filtros". Embaixo, o resumo do que está ativo.
///
/// Não guarda estado: cada mudança devolve um novo [FiltroDesempenho] em
/// [aoMudar], e quem chama o grava na URL.
class BarraFiltrosDesempenho extends StatelessWidget {
  const BarraFiltrosDesempenho({
    super.key,
    required this.filtro,
    required this.materias,
    required this.aoMudar,
  });

  final FiltroDesempenho filtro;

  /// `null` enquanto carrega (ou se falhou): o filtro de matéria fica
  /// desabilitado, mas o resto continua funcionando.
  final List<Materia>? materias;
  final ValueChanged<FiltroDesempenho> aoMudar;

  int get _ativosNaFolha => [
    filtro.materiaId != null,
    filtro.tipo != null,
    filtro.dificuldade != null,
  ].where((ativo) => ativo).length;

  List<String> get _resumoDaFolha => [
    if (filtro.materiaId case final id?)
      materias?.where((m) => m.id == id).firstOrNull?.nome ??
          'Matéria selecionada',
    if (filtro.tipo case final tipo?) tipo.rotulo,
    if (filtro.dificuldade case final nivel?) 'Dificuldade: ${nivel.rotulo}',
  ];

  void _abrirFolha(BuildContext context) {
    mostrarFolhaInferior<void>(
      context,
      builder: (_) => FolhaFiltrosDesempenho(
        filtro: filtro,
        materias: materias,
        aoMudar: aoMudar,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final ativos = _ativosNaFolha;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final semanas in FiltroDesempenho.periodos)
              ChipFiltro(
                rotulo: '$semanas semanas',
                selecionado: filtro.semanas == semanas,
                aoTocar: () => aoMudar(filtro.copiarCom(semanas: semanas)),
              ),
            Semantics(
              label: ativos == 0 ? 'Filtros' : 'Filtros, $ativos ativos',
              excludeSemantics: true,
              button: true,
              child: ChipFiltro(
                rotulo: ativos == 0 ? 'Filtros' : 'Filtros ($ativos)',
                icone: AppIcones.filtros,
                selecionado: false,
                aoTocar: () => _abrirFolha(context),
              ),
            ),
          ],
        ),
        if (ativos > 0) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  _resumoDaFolha.join(' · '),
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: context.coresSM.texto2,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => aoMudar(
                  filtro.copiarCom(
                    semMateria: true,
                    semTipo: true,
                    semDificuldade: true,
                  ),
                ),
                child: const Text('Limpar'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Folha inferior com Matéria, Tipo e Dificuldade.
///
/// Cada toque aplica **na hora** (vai para a URL por [aoMudar], como no
/// histórico); a folha guarda uma cópia do filtro só para mostrar a seleção.
class FolhaFiltrosDesempenho extends StatefulWidget {
  const FolhaFiltrosDesempenho({
    super.key,
    required this.filtro,
    required this.materias,
    required this.aoMudar,
  });

  final FiltroDesempenho filtro;
  final List<Materia>? materias;
  final ValueChanged<FiltroDesempenho> aoMudar;

  @override
  State<FolhaFiltrosDesempenho> createState() => _FolhaFiltrosDesempenhoState();
}

class _FolhaFiltrosDesempenhoState extends State<FolhaFiltrosDesempenho> {
  late FiltroDesempenho _filtro = widget.filtro;

  void _aplicar(FiltroDesempenho novo) {
    setState(() => _filtro = novo);
    widget.aoMudar(novo);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final materias = widget.materias ?? const <Materia>[];

    Widget secao(String titulo, List<Widget> chips) => Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: tema.textTheme.labelSmall),
          const SizedBox(height: 10),
          Wrap(spacing: 10, runSpacing: 10, children: chips),
        ],
      ),
    );

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Filtros', style: tema.textTheme.headlineSmall),
              ),
              // O período fica fora da folha e não é limpo aqui.
              if (_filtro.materiaId != null ||
                  _filtro.tipo != null ||
                  _filtro.dificuldade != null)
                TextButton(
                  onPressed: () => _aplicar(
                    _filtro.copiarCom(
                      semMateria: true,
                      semTipo: true,
                      semDificuldade: true,
                    ),
                  ),
                  child: const Text('Limpar'),
                ),
            ],
          ),
          secao('MATÉRIA', [
            ChipFiltro(
              rotulo: 'Todas as matérias',
              selecionado: _filtro.materiaId == null,
              aoTocar: widget.materias == null
                  ? null
                  : () => _aplicar(_filtro.copiarCom(semMateria: true)),
            ),
            for (final materia in materias)
              ChipFiltro(
                rotulo: materia.nome,
                corPonto: context.coresMateria(materia.cor).cor,
                selecionado: _filtro.materiaId == materia.id,
                aoTocar: () =>
                    _aplicar(_filtro.copiarCom(materiaId: materia.id)),
              ),
          ]),
          secao('TIPO', [
            ChipFiltro(
              rotulo: 'Todos',
              selecionado: _filtro.tipo == null,
              aoTocar: () => _aplicar(_filtro.copiarCom(semTipo: true)),
            ),
            for (final tipo in TipoResposta.values)
              ChipFiltro(
                rotulo: tipo.rotulo,
                selecionado: _filtro.tipo == tipo,
                aoTocar: () => _aplicar(_filtro.copiarCom(tipo: tipo)),
              ),
          ]),
          secao('DIFICULDADE', [
            ChipFiltro(
              rotulo: 'Todas',
              selecionado: _filtro.dificuldade == null,
              aoTocar: () => _aplicar(_filtro.copiarCom(semDificuldade: true)),
            ),
            for (final nivel in FiltroDificuldade.values)
              ChipFiltro(
                rotulo: nivel.rotulo,
                selecionado: _filtro.dificuldade == nivel,
                aoTocar: () =>
                    _aplicar(_filtro.copiarCom(dificuldade: nivel)),
              ),
          ]),
          const SizedBox(height: 24),
          // Os filtros já foram aplicados; o botão só fecha a folha.
          BotaoPrincipal(
            texto: 'Ver resultados',
            aoPressionar: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
