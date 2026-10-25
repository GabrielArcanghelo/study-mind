import 'package:flutter/material.dart';

import '../../../../core/utils/datas.dart';
import '../../data/models/sessao.dart';
import '../../data/regras_sessao.dart';
import '../../providers/sessoes_provider.dart';
import 'etiqueta_situacao.dart';
import 'marcador_materia.dart';

/// Título, matéria, dia, horário previsto (UTC-3) e duração da sessão.
class CabecalhoSessao extends StatelessWidget {
  const CabecalhoSessao({
    super.key,
    required this.sessao,
    required this.assunto,
    required this.situacao,
  });

  final Sessao sessao;
  final AssuntoDoCatalogo? assunto;
  final SituacaoSessao situacao;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final dia = DataCalendario.doInstante(sessao.inicioPrevisto);
    final (horario, duracao) = sessao.imediata
        ? (
            _horarioImediata(sessao),
            'Estudar agora · limite de ${formatarDuracao(sessao.duracao)}',
          )
        : (
            '${Datas.formatarHora(sessao.inicioPrevisto)} às '
                '${Datas.formatarHora(sessao.fimPrevisto)}',
            formatarDuracao(sessao.duracao),
          );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EtiquetaSituacao(situacao: situacao),
            const SizedBox(height: 8),
            Text(sessao.titulo, style: tema.textTheme.titleLarge),
            const SizedBox(height: 4),
            MarcadorMateria(assunto: assunto),
            const SizedBox(height: 12),
            _Linha(
              icone: Icons.calendar_today_outlined,
              texto: '${dia.formatarComDiaDaSemana()}/${dia.ano}',
            ),
            _Linha(icone: Icons.schedule_outlined, texto: horario),
            _Linha(icone: Icons.timelapse_outlined, texto: duracao),
          ],
        ),
      ),
    );
  }

  /// A imediata não tem horário previsto: mostra quando de fato começou
  /// (e terminou, se já foi concluída).
  static String _horarioImediata(Sessao sessao) {
    final inicio = sessao.iniciadaEm ?? sessao.inicioPrevisto;
    final fim = sessao.concluidaEm;
    return fim == null
        ? 'Iniciada às ${Datas.formatarHora(inicio)}'
        : '${Datas.formatarHora(inicio)} às ${Datas.formatarHora(fim)}';
  }
}

class _Linha extends StatelessWidget {
  const _Linha({required this.icone, required this.texto});

  final IconData icone;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icone, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(texto)),
        ],
      ),
    );
  }
}
