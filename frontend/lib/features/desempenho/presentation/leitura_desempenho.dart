import '../../../core/utils/formatadores.dart';
import '../data/models/desempenho.dart';

/// Textos da tela de desempenho, gerados por **regra fixa** (não pela IA):
/// a mesma entrada sempre gera a mesma frase, e dá para testar cada caso.

/// Diferença mínima, em pontos percentuais, para dizer que uma faixa de
/// tempo é melhor que outra (abaixo disso, é "parecido").
const diferencaRelevanteFaixas = 10.0;

/// Diferença mínima entre a primeira e a última semana para falar em
/// subida ou queda.
const diferencaRelevanteSemanas = 5.0;

String _porcento(double valor) => '${Formatadores.percentual(valor)}%';

String _minuscula(String texto) =>
    texto.isEmpty ? texto : texto[0].toLowerCase() + texto.substring(1);

/// `1 resposta`, `3 respostas`.
String quantidadeDeRespostas(int total) =>
    total == 1 ? '1 resposta' : '$total respostas';

/// Tempo típico: `8 s`, `9,5 s`, `1 min 5 s`.
String formatarSegundos(double segundos) {
  if (segundos < 60) return '${Formatadores.percentual(segundos)} s';
  final inteiro = segundos.round();
  final resto = inteiro % 60;
  return resto == 0
      ? '${inteiro ~/ 60} min'
      : '${inteiro ~/ 60} min $resto s';
}

/// Frase de leitura do topo da tela: compara as faixas de tempo e, se der,
/// a primeira com a última semana.
String fraseDeLeitura(Desempenho desempenho) {
  if (desempenho.vazio) {
    return 'Ainda não há respostas com tempo neste período.';
  }
  return [
    _leituraDasFaixas(desempenho.faixas),
    ?_leituraDaTendencia(desempenho.semanas),
  ].join(' ');
}

String _leituraDasFaixas(List<DesempenhoFaixa> faixas) {
  final comDados = faixas.where((f) => f.resumo.taxaAcerto != null).toList();
  if (comDados.length < 2) {
    return 'Ainda há poucas respostas para comparar as faixas de tempo.';
  }
  var melhor = comDados.first;
  var pior = comDados.first;
  for (final faixa in comDados) {
    if (faixa.resumo.taxaAcerto! > melhor.resumo.taxaAcerto!) melhor = faixa;
    if (faixa.resumo.taxaAcerto! < pior.resumo.taxaAcerto!) pior = faixa;
  }
  final diferenca = melhor.resumo.taxaAcerto! - pior.resumo.taxaAcerto!;
  if (diferenca < diferencaRelevanteFaixas) {
    return 'Seu acerto é parecido em todas as faixas de tempo.';
  }
  return 'Você acerta mais quando responde em '
      '${_minuscula(melhor.faixa.rotulo)} '
      '(${_porcento(melhor.resumo.taxaAcerto!)}) do que em '
      '${_minuscula(pior.faixa.rotulo)} '
      '(${_porcento(pior.resumo.taxaAcerto!)}).';
}

String? _leituraDaTendencia(List<DesempenhoSemana> semanas) {
  final comDados = semanas.where((s) => s.resumo.taxaAcerto != null).toList();
  if (comDados.length < 2) return null;
  final primeira = comDados.first.resumo.taxaAcerto!;
  final ultima = comDados.last.resumo.taxaAcerto!;
  if ((ultima - primeira).abs() < diferencaRelevanteSemanas) {
    return 'Seu acerto ficou estável ao longo das semanas.';
  }
  final verbo = ultima > primeira ? 'subiu' : 'caiu';
  return 'Ao longo das semanas, seu acerto $verbo de ${_porcento(primeira)} '
      'para ${_porcento(ultima)}.';
}

String _rotuloDaSemana(DesempenhoSemana semana) =>
    'Semana de ${semana.inicio.formatarDiaMes()}';

/// Resumo do gráfico de barras para leitores de tela.
String resumoDasFaixas(Desempenho desempenho) {
  final itens = [
    for (final faixa in desempenho.faixas)
      '${faixa.faixa.rotulo}: '
          '${faixa.resumo.taxaAcerto == null ? 'poucos dados' : _porcento(faixa.resumo.taxaAcerto!)}, '
          '${quantidadeDeRespostas(faixa.resumo.total)}',
  ];
  return 'Taxa de acerto por tempo de resposta. ${itens.join('; ')}.';
}

/// Resumo do gráfico semanal de acerto para leitores de tela.
String resumoDoAcertoSemanal(Desempenho desempenho) {
  final itens = [
    for (final semana in desempenho.semanas)
      '${_rotuloDaSemana(semana)}: '
          '${semana.resumo.taxaAcerto == null ? 'poucos dados' : _porcento(semana.resumo.taxaAcerto!)}',
  ];
  return 'Taxa de acerto por semana. ${itens.join('; ')}.';
}

/// Resumo do gráfico semanal de tempo típico para leitores de tela.
String resumoDoTempoSemanal(Desempenho desempenho) {
  final itens = [
    for (final semana in desempenho.semanas)
      '${_rotuloDaSemana(semana)}: '
          '${semana.medianaSegundos == null ? 'poucos dados' : formatarSegundos(semana.medianaSegundos!)}',
  ];
  return 'Tempo típico de resposta por semana. ${itens.join('; ')}.';
}
