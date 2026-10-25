import 'dart:collection';

import '../../../core/utils/datas.dart';
import 'models/sessao.dart';

/// Regras da agenda em funções puras: nada aqui lê o relógio sozinho, o
/// "agora" sempre chega por parâmetro. Assim os testes controlam o tempo e o
/// timer nunca depende de um contador local.

/// Igual a `MINUTOS_PARA_CONSIDERAR_ATRASO` em `notificacao_service.py`: a
/// partir daqui o back-end manda a notificação de atraso.
const toleranciaAtraso = Duration(minutes: 5);

/// O back-end aceita cancelar uma sessão já iniciada
/// (`POST /sessoes/<id>/cancelar` também para `em_andamento`). Cancelada não
/// conta tempo estudado nem sequência.
const cancelarEmAndamentoPermitido = true;

/// Na sessão imediata, o aviso de "perto do limite" aparece a partir daqui.
/// O limite em si (4 h) não fica no app: vem da API como a duração da sessão.
const avisoAntesDoTeto = Duration(minutes: 30);

/// O que a tela mostra, combinando o status gravado com o relógio.
enum SituacaoSessao {
  agendada('Agendada'),
  horaDeComecar('Hora de começar'),
  atrasada('Atrasada'),
  emAndamento('Em andamento'),
  tempoEsgotado('Tempo esgotado'),

  /// Sessão imediata que chegou ao teto e ainda não foi concluída nem descartada.
  limiteAtingido('Limite atingido'),
  concluida('Concluída'),
  perdida('Perdida'),
  cancelada('Cancelada');

  const SituacaoSessao(this.rotulo);
  final String rotulo;
}

/// Pendente cujo horário previsto já terminou. O job do back-end vai
/// marcá-la como `perdida` (roda a cada minuto, se o agendador estiver ligado).
bool vencida(Sessao sessao, DateTime agora) =>
    sessao.status == StatusSessao.pendente &&
    !agora.isBefore(sessao.fimPrevisto);

SituacaoSessao situacaoDe(Sessao sessao, DateTime agora) {
  return switch (sessao.status) {
    StatusSessao.pendente when vencida(sessao, agora) => SituacaoSessao.perdida,
    StatusSessao.pendente when agora.isBefore(sessao.inicioPrevisto) =>
      SituacaoSessao.agendada,
    StatusSessao.pendente
        when agora.isBefore(sessao.inicioPrevisto.add(toleranciaAtraso)) =>
      SituacaoSessao.horaDeComecar,
    StatusSessao.pendente => SituacaoSessao.atrasada,
    StatusSessao.emAndamento
        when tempoRestante(sessao, agora) > Duration.zero =>
      SituacaoSessao.emAndamento,
    StatusSessao.emAndamento =>
      sessao.imediata
          ? SituacaoSessao.limiteAtingido
          : SituacaoSessao.tempoEsgotado,
    StatusSessao.concluida => SituacaoSessao.concluida,
    StatusSessao.perdida => SituacaoSessao.perdida,
    StatusSessao.cancelada => SituacaoSessao.cancelada,
  };
}

/// Tempo que falta no timer: a duração planejada **completa**, contada a
/// partir de `iniciada_em` (que vem da API). Por isso o valor continua certo
/// depois de recarregar a página ou reabrir o app.
///
/// Fica entre zero e a duração: o limite superior evita valores absurdos se
/// o relógio do aparelho estiver atrasado em relação ao servidor.
/// Sessão ainda não iniciada mostra a duração inteira.
Duration tempoRestante(Sessao sessao, DateTime agora) {
  final inicio = sessao.iniciadaEm;
  if (inicio == null) return sessao.duracao;
  final restante = sessao.duracao - agora.difference(inicio);
  if (restante.isNegative) return Duration.zero;
  return restante > sessao.duracao ? sessao.duracao : restante;
}

/// Cronômetro progressivo da sessão imediata: tempo desde `iniciada_em`
/// (API), entre zero e o teto ([Sessao.duracao]). Como [tempoRestante], não
/// depende de contador local e sobrevive a recarga e app minimizado.
///
/// Para a sessão imediata, [tempoRestante] é o que falta para o teto.
Duration tempoDecorrido(Sessao sessao, DateTime agora) =>
    sessao.iniciadaEm == null
    ? Duration.zero
    : sessao.duracao - tempoRestante(sessao, agora);

/// Há quanto tempo a sessão está aberta, **sem** o limite do teto. Serve
/// para avisar quem esqueceu o cronômetro ligado ("aberta há 2 dias").
Duration tempoAberta(Sessao sessao, DateTime agora) {
  final inicio = sessao.iniciadaEm;
  if (inicio == null) return Duration.zero;
  final aberta = agora.difference(inicio);
  return aberta.isNegative ? Duration.zero : aberta;
}

/// Imediata em andamento a menos de [avisoAntesDoTeto] do limite.
bool pertoDoTeto(Sessao sessao, DateTime agora) {
  if (!sessao.imediata || sessao.status != StatusSessao.emAndamento) {
    return false;
  }
  final falta = tempoRestante(sessao, agora);
  return falta > Duration.zero && falta <= avisoAntesDoTeto;
}

/// Imediata em andamento que já chegou ao limite: o aluno escolhe entre
/// concluir (registra o teto) e descartar (não registra nada). Nunca é
/// concluída sozinha (RN01).
bool tetoAtingido(Sessao sessao, DateTime agora) =>
    situacaoDe(sessao, agora) == SituacaoSessao.limiteAtingido;

/// Tempo de uma sessão esquecida, arredondado para baixo.
/// Ex.: `5 h`, `1 dia`, `2 dias`.
String formatarTempoAberta(Duration tempo) {
  final dias = tempo.inDays;
  if (dias == 0) return '${tempo.inHours} h';
  return dias == 1 ? '1 dia' : '$dias dias';
}

/// Tempo entre iniciar e concluir; `null` se a sessão não foi concluída.
Duration? tempoEstudado(Sessao sessao) {
  final inicio = sessao.iniciadaEm;
  final fim = sessao.concluidaEm;
  if (inicio == null || fim == null) return null;
  return fim.difference(inicio);
}

bool podeIniciar(Sessao sessao, DateTime agora) =>
    sessao.status == StatusSessao.pendente && !vencida(sessao, agora);

bool podeConcluir(Sessao sessao) => sessao.status == StatusSessao.emAndamento;

bool podeCancelar(
  Sessao sessao,
  DateTime agora, {
  bool emAndamentoPermitido = cancelarEmAndamentoPermitido,
}) =>
    podeIniciar(sessao, agora) ||
    (emAndamentoPermitido && sessao.status == StatusSessao.emAndamento);

/// Sessões agrupadas pelo dia do aluno (UTC-3) do início previsto, com os
/// dias em ordem crescente e, dentro de cada dia, por horário.
SplayTreeMap<DataCalendario, List<Sessao>> agruparPorDia(
  Iterable<Sessao> sessoes,
) {
  final grupos = SplayTreeMap<DataCalendario, List<Sessao>>();
  for (final sessao in sessoes) {
    grupos
        .putIfAbsent(DataCalendario.doInstante(sessao.inicioPrevisto), () => [])
        .add(sessao);
  }
  for (final lista in grupos.values) {
    lista.sort((a, b) => a.inicioPrevisto.compareTo(b.inicioPrevisto));
  }
  return grupos;
}

/// Divisão da aba "Próximas" da agenda em duas partes.
typedef AgendaOrganizada = ({
  List<Sessao> emAndamento,
  SplayTreeMap<DataCalendario, List<Sessao>> proximas,
});

/// - em andamento: no destaque do topo;
/// - próximas: pendentes que ainda podem ser iniciadas, agrupadas por dia.
///
/// O resto (concluídas, perdidas, canceladas e pendentes já vencidas) é
/// histórico e fica na aba "Histórico", que o busca já filtrado no servidor.
AgendaOrganizada organizarAgenda(Iterable<Sessao> sessoes, DateTime agora) {
  final emAndamento = <Sessao>[];
  final proximas = <Sessao>[];
  for (final sessao in sessoes) {
    if (sessao.status == StatusSessao.emAndamento) {
      emAndamento.add(sessao);
    } else if (podeIniciar(sessao, agora)) {
      proximas.add(sessao);
    }
  }
  return (emAndamento: emAndamento, proximas: agruparPorDia(proximas));
}

/// Data que posiciona a sessão no histórico. Tem de ser a mesma regra do
/// back-end: a concluída vale pelo dia em que terminou (como as metas e a
/// sequência); as demais, pelo horário em que estavam marcadas.
DataCalendario dataNoHistorico(Sessao sessao) {
  final conclusao = sessao.concluidaEm;
  final referencia =
      sessao.status == StatusSessao.concluida && conclusao != null
      ? conclusao
      : sessao.inicioPrevisto;
  return DataCalendario.doInstante(referencia);
}

/// Agrupa as sessões do histórico por dia, **mantendo a ordem recebida**: o
/// servidor já as manda da mais recente para a mais antiga, e novas páginas
/// continuam de onde a anterior parou (o último dia pode se repetir).
List<({DataCalendario dia, List<Sessao> sessoes})> agruparHistorico(
  Iterable<Sessao> sessoes,
) {
  final grupos = <({DataCalendario dia, List<Sessao> sessoes})>[];
  for (final sessao in sessoes) {
    final dia = dataNoHistorico(sessao);
    if (grupos.isNotEmpty && grupos.last.dia == dia) {
      grupos.last.sessoes.add(sessao);
    } else {
      grupos.add((dia: dia, sessoes: [sessao]));
    }
  }
  return grupos;
}

/// Horário sugerido no formulário: a próxima "hora cheia" ou "e meia".
/// Ex.: 14:10 → 14:30; 14:30 → 15:00; 23:45 → 00:00 do dia seguinte.
/// Como o fuso do aluno tem deslocamento de horas inteiras, arredondar em
/// UTC dá o mesmo resultado que arredondar em UTC-3.
DateTime proximaMeiaHora(DateTime agora) {
  final utc = agora.toUtc();
  // DateTime.utc normaliza minuto 60 para a hora seguinte (e vira o dia).
  return DateTime.utc(
    utc.year,
    utc.month,
    utc.day,
    utc.hour,
    utc.minute < 30 ? 30 : 60,
  );
}

/// Cabeçalho de um dia na agenda: `Hoje`, `Amanhã`, `Ontem` ou `qua., 14/10`.
String rotuloDoDia(DataCalendario dia, DataCalendario hoje) {
  if (dia == hoje) return 'Hoje';
  if (dia == hoje.somarDias(1)) return 'Amanhã';
  if (dia == hoje.somarDias(-1)) return 'Ontem';
  return dia.formatarComDiaDaSemana();
}

/// Ex.: `1:05:09`, `25:00`, `0:09`.
String formatarCronometro(Duration tempo) {
  final horas = tempo.inHours;
  final minutos = tempo.inMinutes.remainder(60);
  final segundos = tempo.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (horas > 0) {
    return '$horas:${minutos.toString().padLeft(2, '0')}:$segundos';
  }
  return '$minutos:$segundos';
}

/// Ex.: `45 min`, `1 h`, `1 h 30 min`.
String formatarDuracao(Duration duracao) {
  final horas = duracao.inHours;
  final minutos = duracao.inMinutes.remainder(60);
  if (horas == 0) return '$minutos min';
  return minutos == 0 ? '$horas h' : '$horas h $minutos min';
}
