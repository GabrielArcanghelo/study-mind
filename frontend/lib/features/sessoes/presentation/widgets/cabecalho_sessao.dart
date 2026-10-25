import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/paleta_materias.dart';
import '../../../../core/utils/datas.dart';
import '../../data/models/sessao.dart';
import '../../data/regras_sessao.dart';
import '../../providers/sessoes_provider.dart';
import 'etiqueta_situacao.dart';

/// Título, matéria, dia, horário previsto (UTC-3) e duração da sessão, num
/// cartão com três blocos (Data · Horário · Duração).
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
    final c = context.coresSM;
    final assunto = this.assunto;
    final dia = DataCalendario.doInstante(sessao.inicioPrevisto);
    final (horario, duracao) = sessao.imediata
        ? (
            horarioDaImediata(sessao),
            'Estudar agora · limite de ${formatarDuracao(sessao.duracao)}',
          )
        : (
            '${Datas.formatarHora(sessao.inicioPrevisto)} às '
                '${Datas.formatarHora(sessao.fimPrevisto)}',
            formatarDuracao(sessao.duracao),
          );

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRaios.folha - 4),
        side: BorderSide(color: c.borda),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (assunto != null)
                  Flexible(child: ChipMateria(assunto: assunto))
                else
                  const Spacer(),
                const SizedBox(width: 8),
                if (assunto != null) const Spacer(),
                EtiquetaSituacao(situacao: situacao),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              sessao.titulo,
              style: tema.textTheme.headlineSmall,
            ),
            if (assunto != null) ...[
              const SizedBox(height: 4),
              Text(
                'Assunto: ${assunto.assuntoNome}',
                style: tema.textTheme.bodyMedium?.copyWith(color: c.textoSuave),
              ),
            ],
            const SizedBox(height: 16),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _Bloco(
                      icone: AppIcones.data,
                      rotulo: 'Data',
                      // O ano só aparece se não for o atual (cabe no bloco).
                      valor: dia.ano == DataCalendario.hojeDoAluno().ano
                          ? dia.formatarComDiaDaSemana()
                          : '${dia.formatarComDiaDaSemana()}/${dia.ano}',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Bloco(
                      icone: AppIcones.relogio,
                      rotulo: 'Horário',
                      valor: horario,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Bloco(
                      icone: AppIcones.timer,
                      rotulo: 'Duração',
                      valor: duracao,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A imediata não tem horário previsto: mostra quando de fato começou
  /// (e terminou, se já foi concluída).
  static String horarioDaImediata(Sessao sessao) {
    final inicio = sessao.iniciadaEm ?? sessao.inicioPrevisto;
    final fim = sessao.concluidaEm;
    return fim == null
        ? 'Iniciada às ${Datas.formatarHora(inicio)}'
        : '${Datas.formatarHora(inicio)} às ${Datas.formatarHora(fim)}';
  }
}

/// Topo do modo foco (sessão em andamento): pílula da matéria e o assunto.
class CabecalhoFoco extends StatelessWidget {
  const CabecalhoFoco({super.key, required this.sessao, required this.assunto});

  final Sessao sessao;
  final AssuntoDoCatalogo? assunto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final assunto = this.assunto;
    return Column(
      children: [
        if (assunto != null) ...[
          ChipMateria(assunto: assunto, neutro: true),
          const SizedBox(height: 10),
        ],
        Text(
          assunto?.assuntoNome ?? sessao.titulo,
          textAlign: TextAlign.center,
          style: tema.textTheme.titleLarge,
        ),
        if (sessao.imediata) ...[
          const SizedBox(height: 4),
          Text(
            'Estudar agora · limite de ${formatarDuracao(sessao.duracao)}',
            style: tema.textTheme.bodySmall?.copyWith(color: c.textoSuave),
          ),
        ],
      ],
    );
  }
}

/// Pílula com o ponto e o nome da matéria.
class ChipMateria extends StatelessWidget {
  const ChipMateria({super.key, required this.assunto, this.neutro = false});

  final AssuntoDoCatalogo assunto;

  /// Fundo neutro (modo foco) em vez do tom claro da matéria.
  final bool neutro;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final cores = context.coresMateria(assunto.materiaCor);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: neutro ? c.superficie : cores.tomClaro,
        borderRadius: BorderRadius.circular(AppRaios.pilula),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: cores.cor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                assunto.materiaNome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: neutro ? c.texto2 : cores.texto,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bloco extends StatelessWidget {
  const _Bloco({required this.icone, required this.rotulo, required this.valor});

  final IconData icone;
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final tema = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.fundo,
        borderRadius: BorderRadius.circular(AppRaios.campo + 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 20, color: c.primaria),
          const SizedBox(height: 8),
          Text(rotulo, style: tema.textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(
            valor,
            style: tema.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
