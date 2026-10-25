import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/paleta_materias.dart';
import '../../../../core/utils/datas.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../data/models/filtro_historico.dart';
import '../../data/models/sessao.dart';
import '../../providers/sessoes_provider.dart';

/// Rótulos dos status no filtro do histórico.
const rotulosStatusHistorico = {
  StatusSessao.concluida: 'Concluídas',
  StatusSessao.cancelada: 'Canceladas',
  StatusSessao.perdida: 'Perdidas',
};

/// Rótulo do período "Personalizado": as datas escolhidas, quando houver.
String rotuloDoPeriodo(FiltroHistorico filtro, DataCalendario hoje) {
  final de = filtro.de;
  final ate = filtro.ate;
  if (filtro.periodo != PeriodoHistorico.personalizado ||
      de == null ||
      ate == null) {
    return filtro.periodo.rotulo;
  }
  String formatar(DataCalendario dia) =>
      dia.ano == hoje.ano ? dia.formatarDiaMes() : dia.formatar();
  return '${formatar(de)} – ${formatar(ate)}';
}

/// Abre o seletor de período (estilizado pelo `DatePickerThemeData` do
/// tema) e devolve o filtro com o intervalo escolhido, ou `null`.
Future<FiltroHistorico?> escolherPeriodoPersonalizado(
  BuildContext context,
  FiltroHistorico filtro,
  DataCalendario hoje,
) async {
  final atual = filtro.intervalo(hoje);
  DateTime comoData(DataCalendario dia) => DateTime(dia.ano, dia.mes, dia.dia);

  final escolhido = await showDateRangePicker(
    context: context,
    firstDate: DateTime(2020),
    lastDate: comoData(hoje),
    initialDateRange: DateTimeRange(
      start: comoData(atual.de),
      end: comoData(atual.ate),
    ),
    helpText: 'Escolha o período',
    saveText: 'Aplicar',
  );
  if (escolhido == null) return null;

  // O seletor trabalha com dias de calendário; só ano, mês e dia importam.
  DataCalendario dia(DateTime data) =>
      DataCalendario(data.year, data.month, data.day);
  return FiltroHistorico.personalizado(
    materiaId: filtro.materiaId,
    status: filtro.status,
    de: dia(escolhido.start),
    ate: dia(escolhido.end),
  );
}

/// Folha inferior com os filtros do histórico: Período, Matéria e Status.
///
/// Cada toque aplica **na hora** (vai para a URL por [aoMudar], como antes);
/// a folha guarda uma cópia do filtro só para mostrar a seleção atual.
class FolhaFiltrosHistorico extends StatefulWidget {
  const FolhaFiltrosHistorico({
    super.key,
    required this.filtro,
    required this.catalogo,
    required this.hoje,
    required this.aoMudar,
    this.emPainel = false,
  });

  final FiltroHistorico filtro;
  final CatalogoAssuntos? catalogo;
  final DataCalendario hoje;
  final ValueChanged<FiltroHistorico> aoMudar;

  /// Coluna fixa ao lado da lista (navegador): sem o botão de fechar, e o
  /// filtro acompanha a URL.
  final bool emPainel;

  @override
  State<FolhaFiltrosHistorico> createState() => _FolhaFiltrosHistoricoState();
}

class _FolhaFiltrosHistoricoState extends State<FolhaFiltrosHistorico> {
  late FiltroHistorico _filtro = widget.filtro;

  @override
  void didUpdateWidget(FolhaFiltrosHistorico antiga) {
    super.didUpdateWidget(antiga);
    // No painel o filtro chega sempre atualizado (da URL). Na folha, não:
    // ela recebeu uma cópia ao abrir, e a seleção local é a que vale.
    if (widget.emPainel && widget.filtro != antiga.filtro) {
      _filtro = widget.filtro;
    }
  }

  void _aplicar(FiltroHistorico novo) {
    setState(() => _filtro = novo);
    widget.aoMudar(novo);
  }

  Future<void> _personalizado() async {
    final novo = await escolherPeriodoPersonalizado(
      context,
      _filtro,
      widget.hoje,
    );
    if (novo != null && mounted) _aplicar(novo);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final materias = widget.catalogo?.materias ?? const <MateriaDoCatalogo>[];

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
                child: Text(
                  'Filtros',
                  style: widget.emPainel
                      ? tema.textTheme.titleLarge
                      : tema.textTheme.headlineSmall,
                ),
              ),
              if (_filtro.temFiltrosAtivos)
                TextButton(
                  onPressed: () => _aplicar(const FiltroHistorico()),
                  child: const Text('Limpar'),
                ),
            ],
          ),
          secao('PERÍODO', [
            for (final periodo in const [
              PeriodoHistorico.ultimos7Dias,
              PeriodoHistorico.ultimos30Dias,
              PeriodoHistorico.esteMes,
            ])
              ChipFiltro(
                rotulo: periodo.rotulo,
                selecionado: _filtro.periodo == periodo,
                aoTocar: () => _aplicar(_filtro.comPeriodo(periodo)),
              ),
            ChipFiltro(
              rotulo: _filtro.periodo == PeriodoHistorico.personalizado
                  ? rotuloDoPeriodo(_filtro, widget.hoje)
                  : PeriodoHistorico.personalizado.rotulo,
              icone: AppIcones.periodo,
              selecionado: _filtro.periodo == PeriodoHistorico.personalizado,
              aoTocar: _personalizado,
            ),
          ]),
          secao('MATÉRIA', [
            ChipFiltro(
              rotulo: 'Todas as matérias',
              selecionado: _filtro.materiaId == null,
              aoTocar: widget.catalogo == null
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
          secao('STATUS', [
            ChipFiltro(
              rotulo: 'Todos os status',
              selecionado: _filtro.status == null,
              aoTocar: () => _aplicar(_filtro.copiarCom(semStatus: true)),
            ),
            for (final status in statusDoHistorico)
              ChipFiltro(
                rotulo: rotulosStatusHistorico[status]!,
                selecionado: _filtro.status == status,
                aoTocar: () => _aplicar(_filtro.copiarCom(status: status)),
              ),
          ]),
          if (!widget.emPainel) ...[
            const SizedBox(height: 24),
            // Os filtros já foram aplicados; o botão só fecha a folha. O
            // design pede "Mostrar N sessões", mas o total só chega depois.
            BotaoPrincipal(
              texto: 'Ver resultados',
              aoPressionar: () => Navigator.pop(context),
            ),
          ],
        ],
      ),
    );
  }
}

/// Chip de filtro do design: altura 40, raio 12, borda `bordaCampo`;
/// selecionado ganha borda azul, fundo `primariaSuave` e ✓.
class ChipFiltro extends StatelessWidget {
  const ChipFiltro({
    super.key,
    required this.rotulo,
    required this.selecionado,
    required this.aoTocar,
    this.icone,
    this.corPonto,
  });

  final String rotulo;
  final bool selecionado;
  final VoidCallback? aoTocar;
  final IconData? icone;

  /// Ponto colorido à esquerda (cor da matéria).
  final Color? corPonto;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final raio = BorderRadius.circular(AppRaios.icone);
    final corTexto = selecionado ? c.primariaTextoSuave : c.texto2;
    return Semantics(
      selected: selecionado,
      button: true,
      child: Material(
        color: selecionado ? c.primariaSuave : c.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: raio,
          side: BorderSide(
            color: selecionado ? c.primaria : c.bordaCampo,
            width: 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: raio,
          onTap: aoTocar,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selecionado && corPonto == null) ...[
                    Icon(AppIcones.confirmar, size: 16, color: corTexto),
                    const SizedBox(width: 6),
                  ] else if (icone != null) ...[
                    Icon(icone, size: 16, color: corTexto),
                    const SizedBox(width: 6),
                  ],
                  if (corPonto != null) ...[
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: corPonto,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      rotulo,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: corTexto,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
