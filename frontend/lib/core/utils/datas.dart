import 'package:intl/intl.dart';

/// Conversão e formatação de datas, num só lugar.
///
/// O back-end trafega ISO 8601 em UTC com sufixo `Z`, e o "dia do aluno" é
/// calculado em UTC-3 **fixo**. Por isso nunca usamos `toLocal()`, que
/// dependeria do fuso do aparelho: o deslocamento é aplicado aqui.
abstract final class Datas {
  static const deslocamentoAluno = Duration(hours: -3);

  /// Lê uma data da API (ex.: `2026-10-13T14:30:00.123456Z`). Devolve
  /// `null` quando o campo é nulo, para tolerar respostas parciais.
  static DateTime? lerDaApi(Object? valor) {
    if (valor is! String) return null;
    return DateTime.parse(valor).toUtc();
  }

  /// Instante em UTC → "relógio" do aluno (UTC-3).
  ///
  /// O resultado só serve para exibição: seus campos (hora, dia...) já estão
  /// no fuso do aluno, embora o objeto continue marcado como UTC.
  static DateTime paraAluno(DateTime instante) =>
      instante.toUtc().add(deslocamentoAluno);

  /// Caminho inverso de [paraAluno]: um dia e um horário escolhidos pelo
  /// aluno (UTC-3) viram o instante em UTC.
  /// Ex.: 13/10 às 23:30 → `2026-10-14T02:30:00Z`.
  static DateTime instanteDoAluno(DataCalendario dia, int hora, int minuto) =>
      DateTime.utc(
        dia.ano,
        dia.mes,
        dia.dia,
        hora,
        minuto,
      ).subtract(deslocamentoAluno);

  /// Instante para enviar à API: UTC, com `Z` e **sem milissegundos**
  /// (`toIso8601String()` geraria `.000Z`). Ex.: `2026-10-14T02:30:00Z`.
  static String paraApi(DateTime instante) {
    final utc = instante.toUtc();
    String dois(int valor) => valor.toString().padLeft(2, '0');
    return '${utc.year.toString().padLeft(4, '0')}-${dois(utc.month)}-'
        '${dois(utc.day)}T${dois(utc.hour)}:${dois(utc.minute)}:'
        '${dois(utc.second)}Z';
  }

  /// Ex.: `23:30`.
  static String formatarHora(DateTime instante) =>
      DateFormat('HH:mm', 'pt_BR').format(paraAluno(instante));

  /// Ex.: `13/10/2026`.
  static String formatarData(DateTime instante) =>
      DateFormat('dd/MM/yyyy', 'pt_BR').format(paraAluno(instante));

  /// Ex.: `13/10/2026 às 11:30`.
  static String formatarDataHora(DateTime instante) =>
      DateFormat("dd/MM/yyyy 'às' HH:mm", 'pt_BR').format(paraAluno(instante));

  /// Ex.: `Sexta, 23 de outubro` (dia do aluno, UTC-3).
  static String formatarDiaPorExtenso(DateTime instante) {
    final local = paraAluno(instante);
    final semana = DateFormat('EEEE', 'pt_BR').format(local).split('-').first;
    final dia = DateFormat("d 'de' MMMM", 'pt_BR').format(local);
    return '${semana[0].toUpperCase()}${semana.substring(1)}, $dia';
  }
}

/// Data de calendário (dia, mês e ano), **sem hora e sem fuso**.
///
/// O back-end manda algumas datas só como dia, ex.: `proxima_revisao`
/// = `"2026-10-14"`, já calculado no dia do aluno. Elas não são instantes:
/// - `DateTime.parse("2026-10-14")` criaria meia-noite no fuso do aparelho;
/// - e passar isso para [Datas.formatarData] subtrairia 3 h, mostrando 13/10.
///
/// Um tipo próprio impede essa mistura já na compilação.
class DataCalendario implements Comparable<DataCalendario> {
  const DataCalendario(this.ano, this.mes, this.dia);

  /// Lê o formato `AAAA-MM-DD` da API. Lança [FormatException] se for
  /// inválido (inclusive datas impossíveis, como 30/02).
  factory DataCalendario.daApi(String valor) {
    final partes = _formatoApi.firstMatch(valor);
    if (partes != null) {
      final data = DataCalendario(
        int.parse(partes[1]!),
        int.parse(partes[2]!),
        int.parse(partes[3]!),
      );
      final conferida = data._comoDateTime;
      if (conferida.month == data.mes && conferida.day == data.dia) {
        return data;
      }
    }
    throw FormatException('Data inválida (esperado AAAA-MM-DD)', valor);
  }

  /// Dia do aluno (UTC-3 fixo) em que cai um [instante].
  /// Ex.: `2026-10-14T02:30:00Z` → 13/10/2026.
  factory DataCalendario.doInstante(DateTime instante) {
    final aluno = Datas.paraAluno(instante);
    return DataCalendario(aluno.year, aluno.month, aluno.day);
  }

  /// Hoje no dia do aluno (UTC-3 fixo). [agora] existe para os testes.
  factory DataCalendario.hojeDoAluno([DateTime? agora]) =>
      DataCalendario.doInstante(agora ?? DateTime.now());

  static final _formatoApi = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  final int ano;
  final int mes;
  final int dia;

  /// Só para cálculos e formatação; nenhum fuso é aplicado.
  DateTime get _comoDateTime => DateTime.utc(ano, mes, dia);

  bool depoisDe(DataCalendario outra) => compareTo(outra) > 0;

  /// Soma (ou subtrai, se negativo) dias de calendário.
  DataCalendario somarDias(int dias) {
    final data = _comoDateTime.add(Duration(days: dias));
    return DataCalendario(data.year, data.month, data.day);
  }

  /// Instante (UTC) em que este dia começa para o aluno: 00:00 em UTC-3.
  DateTime inicioNoAluno() => Datas.instanteDoAluno(this, 0, 0);

  /// Ex.: `14/10/2026`.
  String formatar() => DateFormat('dd/MM/yyyy', 'pt_BR').format(_comoDateTime);

  /// Ex.: `14/10`.
  String formatarDiaMes() => DateFormat('dd/MM', 'pt_BR').format(_comoDateTime);

  /// Ex.: `qua., 14/10`.
  String formatarComDiaDaSemana() =>
      DateFormat('EEE, dd/MM', 'pt_BR').format(_comoDateTime);

  /// Ex.: `2026-10-14`.
  String paraApi() =>
      '${ano.toString().padLeft(4, '0')}-'
      '${mes.toString().padLeft(2, '0')}-${dia.toString().padLeft(2, '0')}';

  @override
  int compareTo(DataCalendario outra) =>
      _comoDateTime.compareTo(outra._comoDateTime);

  @override
  bool operator ==(Object other) =>
      other is DataCalendario &&
      other.ano == ano &&
      other.mes == mes &&
      other.dia == dia;

  @override
  int get hashCode => Object.hash(ano, mes, dia);

  @override
  String toString() => paraApi();
}
