import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/utils/formatadores.dart';
import '../../../../shared/widgets/aviso_inline.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../data/models/desempenho.dart';
import '../leitura_desempenho.dart';
import 'grafico_acerto_por_faixa.dart';
import 'grafico_semanal.dart';

/// Conteúdo da tela de desempenho já com os dados: leitura, resumo geral e
/// os três gráficos. Em telas largas (navegador), duas colunas.
class ConteudoDesempenho extends StatelessWidget {
  const ConteudoDesempenho({super.key, required this.desempenho});

  final Desempenho desempenho;

  static const _larguraDuasColunas = 840.0;

  @override
  Widget build(BuildContext context) {
    final excluidas = desempenho.excluidasSemTempo;
    final avisoExcluidas = excluidas == 0
        ? null
        : AvisoInline(
            tipo: TipoAviso.atencao,
            icone: AppIcones.historico,
            mensagem: excluidas == 1
                ? '1 resposta antiga, sem tempo registrado, ficou de fora.'
                : '$excluidas respostas antigas, sem tempo registrado, '
                      'ficaram de fora.',
          );

    if (desempenho.vazio) {
      return Column(
        children: [
          const EstadoVazio(
            icone: AppIcones.desempenho,
            titulo: 'Sem respostas neste período',
            mensagem:
                'Responda questionários ou revise flashcards para ver como '
                'o tempo de resposta influencia seu acerto.',
          ),
          if (avisoExcluidas != null) ...[
            const SizedBox(height: 16),
            avisoExcluidas,
          ],
        ],
      );
    }

    final resumo = [
      AvisoInline(
        tipo: TipoAviso.info,
        icone: AppIcones.dominio,
        titulo: 'Leitura',
        mensagem: fraseDeLeitura(desempenho),
      ),
      if (avisoExcluidas != null) ...[
        const SizedBox(height: 12),
        avisoExcluidas,
      ],
      const SizedBox(height: 12),
      _ResumoGeral(desempenho: desempenho),
      const SizedBox(height: 16),
      _CartaoGrafico(
        titulo: 'Acerto por tempo de resposta',
        explicacao:
            'Quanto você acerta quando responde em cada faixa de tempo.',
        grafico: GraficoAcertoPorFaixa(
          faixas: desempenho.faixas,
          resumo: resumoDasFaixas(desempenho),
        ),
      ),
    ];
    final semanal = [
      _CartaoGrafico(
        titulo: 'Acerto por semana',
        explicacao: 'Semanas de segunda a domingo.',
        grafico: GraficoSemanal(
          pontos: [
            for (final semana in desempenho.semanas)
              (semana: semana.inicio, valor: semana.resumo.taxaAcerto),
          ],
          maxY: 100,
          intervaloY: 25,
          formatarValor: (valor) => '${Formatadores.percentual(valor)}%',
          resumo: resumoDoAcertoSemanal(desempenho),
        ),
      ),
      const SizedBox(height: 16),
      _CartaoGrafico(
        titulo: 'Tempo típico por semana',
        explicacao:
            'Mediana: metade das respostas foi mais rápida que isso.',
        grafico: _GraficoTempo(desempenho: desempenho),
      ),
      const SizedBox(height: 12),
      Text(
        'Faixas e semanas com menos de ${desempenho.minimoRespostas} '
        'respostas aparecem como "poucos dados" e ficam sem ponto.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ];

    return LayoutBuilder(
      builder: (context, restricoes) {
        if (restricoes.maxWidth < _larguraDuasColunas) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [...resumo, const SizedBox(height: 16), ...semanal],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: resumo,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: semanal,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Linha do tempo típico, com a escala do eixo ajustada aos dados.
class _GraficoTempo extends StatelessWidget {
  const _GraficoTempo({required this.desempenho});

  final Desempenho desempenho;

  /// Passos "redondos" para o eixo; usa o menor que dê até 4 linhas.
  static const _passos = [5.0, 10.0, 15.0, 30.0, 60.0, 120.0, 300.0];

  static String _eixo(double segundos) =>
      segundos >= 60 && segundos % 60 == 0
      ? '${segundos ~/ 60} min'
      : '${segundos.toInt()} s';

  @override
  Widget build(BuildContext context) {
    final medianas = desempenho.semanas
        .map((semana) => semana.medianaSegundos)
        .nonNulls;
    final maior = medianas.isEmpty
        ? 60.0
        : medianas.reduce((a, b) => a > b ? a : b) * 1.1;
    final passo = _passos.firstWhere(
      (passo) => maior / passo <= 4,
      orElse: () => _passos.last,
    );
    return GraficoSemanal(
      pontos: [
        for (final semana in desempenho.semanas)
          (semana: semana.inicio, valor: semana.medianaSegundos),
      ],
      maxY: (maior / passo).ceil() * passo,
      intervaloY: passo,
      formatarValor: _eixo,
      resumo: resumoDoTempoSemanal(desempenho),
    );
  }
}

/// Três números do período: acerto geral, tempo típico e respostas.
class _ResumoGeral extends StatelessWidget {
  const _ResumoGeral({required this.desempenho});

  final Desempenho desempenho;

  @override
  Widget build(BuildContext context) {
    final taxa = desempenho.geral.taxaAcerto;
    final mediana = desempenho.medianaGeralSegundos;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: Row(
          children: [
            _Numero(
              valor: taxa == null ? '—' : '${Formatadores.percentual(taxa)}%',
              rotulo: 'acerto geral',
            ),
            _Numero(
              valor: mediana == null ? '—' : formatarSegundos(mediana),
              rotulo: 'tempo típico',
            ),
            _Numero(
              valor: '${desempenho.totalRespostas}',
              rotulo: desempenho.totalRespostas == 1 ? 'resposta' : 'respostas',
            ),
          ],
        ),
      ),
    );
  }
}

class _Numero extends StatelessWidget {
  const _Numero({required this.valor, required this.rotulo});

  final String valor;
  final String rotulo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Expanded(
      child: Semantics(
        label: '$rotulo: $valor',
        excludeSemantics: true,
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                valor,
                maxLines: 1,
                style: tema.textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              rotulo,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodySmall?.copyWith(
                color: context.coresSM.texto2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cartão com título, explicação curta e o gráfico.
class _CartaoGrafico extends StatelessWidget {
  const _CartaoGrafico({
    required this.titulo,
    required this.explicacao,
    required this.grafico,
  });

  final String titulo;
  final String explicacao;
  final Widget grafico;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: tema.textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(explicacao, style: tema.textTheme.bodySmall),
            const SizedBox(height: 16),
            grafico,
          ],
        ),
      ),
    );
  }
}
