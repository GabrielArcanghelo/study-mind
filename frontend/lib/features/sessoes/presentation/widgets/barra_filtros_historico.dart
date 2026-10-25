import 'package:flutter/material.dart';

import '../../../../core/utils/datas.dart';
import '../../data/models/filtro_historico.dart';
import '../../data/models/sessao.dart';
import '../../providers/sessoes_provider.dart';

/// Filtros do histórico: matéria, status e período (atalhos + personalizado).
///
/// Não guarda estado: cada mudança devolve um novo [FiltroHistorico] em
/// [aoMudar], e quem chama o grava na URL.
class BarraFiltrosHistorico extends StatelessWidget {
  const BarraFiltrosHistorico({
    super.key,
    required this.filtro,
    required this.catalogo,
    required this.aoMudar,
    required this.hoje,
  });

  final FiltroHistorico filtro;

  /// `null` enquanto carrega (ou se falhou): o filtro de matéria fica
  /// desabilitado, mas o resto continua funcionando.
  final CatalogoAssuntos? catalogo;
  final ValueChanged<FiltroHistorico> aoMudar;
  final DataCalendario hoje;

  static const _rotulosStatus = {
    StatusSessao.concluida: 'Concluídas',
    StatusSessao.cancelada: 'Canceladas',
    StatusSessao.perdida: 'Perdidas',
  };

  Future<void> _escolherIntervalo(BuildContext context) async {
    final atual = filtro.intervalo(hoje);
    DateTime comoData(DataCalendario dia) =>
        DateTime(dia.ano, dia.mes, dia.dia);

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
    if (escolhido == null) return;

    // O seletor trabalha com dias de calendário; só ano, mês e dia importam.
    DataCalendario dia(DateTime data) =>
        DataCalendario(data.year, data.month, data.day);
    aoMudar(
      FiltroHistorico.personalizado(
        materiaId: filtro.materiaId,
        status: filtro.status,
        de: dia(escolhido.start),
        ate: dia(escolhido.end),
      ),
    );
  }

  String _rotuloPersonalizado() {
    final de = filtro.de;
    final ate = filtro.ate;
    if (filtro.periodo != PeriodoHistorico.personalizado ||
        de == null ||
        ate == null) {
      return PeriodoHistorico.personalizado.rotulo;
    }
    String formatar(DataCalendario dia) =>
        dia.ano == hoje.ano ? dia.formatarDiaMes() : dia.formatar();
    return '${formatar(de)} – ${formatar(ate)}';
  }

  @override
  Widget build(BuildContext context) {
    final materias = catalogo?.materias ?? const <MateriaDoCatalogo>[];
    final materiaId = filtro.materiaId;
    final materiaConhecida = materias.any((materia) => materia.id == materiaId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<int?>(
          // A URL pode mudar por fora (limpar filtros, voltar): recria o campo.
          key: ValueKey(materiaId),
          initialValue: materiaId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Matéria'),
          onChanged: catalogo == null
              ? null
              : (id) => aoMudar(
                  id == null
                      ? filtro.copiarCom(semMateria: true)
                      : filtro.copiarCom(materiaId: id),
                ),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('Todas as matérias'),
            ),
            for (final materia in materias)
              DropdownMenuItem<int?>(
                value: materia.id,
                child: Text(materia.nome, overflow: TextOverflow.ellipsis),
              ),
            // Matéria da URL que não está (ainda) no catálogo.
            if (materiaId != null && !materiaConhecida)
              DropdownMenuItem<int?>(
                value: materiaId,
                child: const Text('Matéria selecionada'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            ChoiceChip(
              label: const Text('Todos os status'),
              selected: filtro.status == null,
              onSelected: (_) => aoMudar(filtro.copiarCom(semStatus: true)),
            ),
            for (final status in statusDoHistorico)
              ChoiceChip(
                label: Text(_rotulosStatus[status]!),
                selected: filtro.status == status,
                onSelected: (_) => aoMudar(filtro.copiarCom(status: status)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final periodo in const [
              PeriodoHistorico.ultimos7Dias,
              PeriodoHistorico.ultimos30Dias,
              PeriodoHistorico.esteMes,
            ])
              ChoiceChip(
                label: Text(periodo.rotulo),
                selected: filtro.periodo == periodo,
                onSelected: (_) => aoMudar(filtro.comPeriodo(periodo)),
              ),
            ChoiceChip(
              avatar: const Icon(Icons.date_range, size: 18),
              label: Text(_rotuloPersonalizado()),
              selected: filtro.periodo == PeriodoHistorico.personalizado,
              onSelected: (_) => _escolherIntervalo(context),
            ),
          ],
        ),
      ],
    );
  }
}
