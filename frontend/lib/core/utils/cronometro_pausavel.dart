/// Teto de tempo por resposta (10 min), o mesmo que o back-end aceita: um
/// aluno que deixa a questão aberta e sai não deve distorcer a mediana.
const tempoMaximoResposta = Duration(minutes: 10);

/// Mede, para cada item (questão ou flashcard, pelo id), o tempo em que ele
/// esteve **em foco**. Só um item fica em foco por vez; voltar a um item
/// soma ao tempo que ele já tinha.
///
/// O tempo que vale é o acumulado até a última **marca** do item:
/// - questão: a última vez que o aluno escolheu (ou trocou) a alternativa.
///   Reler depois, sem trocar, não soma;
/// - flashcard: o toque em "Mostrar resposta" (tempo de lembrar).
///
/// Enquanto pausado (app em segundo plano ou aba oculta), nada é contado.
/// O [relogio] é injetável para os testes.
class CronometroPausavel {
  CronometroPausavel({DateTime Function()? relogio})
    : _agora = relogio ?? DateTime.now;

  final DateTime Function() _agora;
  final _acumulado = <int, Duration>{};
  final _ateMarca = <int, Duration>{};

  int? _emFoco;
  bool _pausado = false;

  /// Início do trecho em andamento; `null` sem foco ou pausado.
  DateTime? _inicioTrecho;

  /// Põe [id] em foco, encerrando o trecho do item anterior.
  void focar(int id) {
    if (_emFoco == id) return;
    _fecharTrecho();
    _emFoco = id;
    _abrirTrecho();
  }

  /// Congela o tempo de [id] até agora (focando-o, se ainda não estava).
  void marcar(int id) {
    focar(id);
    _fecharTrecho();
    _abrirTrecho();
    _ateMarca[id] = _acumulado[id] ?? Duration.zero;
  }

  void pausar() {
    _fecharTrecho();
    _pausado = true;
  }

  void retomar() {
    if (!_pausado) return;
    _pausado = false;
    _abrirTrecho();
  }

  /// Segundos até a última marca de [id], com o teto de 10 min; `null` se
  /// o item nunca foi marcado.
  int? segundosAteMarca(int id) {
    final tempo = _ateMarca[id];
    if (tempo == null) return null;
    return (tempo > tempoMaximoResposta ? tempoMaximoResposta : tempo)
        .inSeconds;
  }

  /// Apaga tudo (ex.: refazer o questionário). Mantém a pausa, se houver.
  void zerar() {
    _acumulado.clear();
    _ateMarca.clear();
    _emFoco = null;
    _inicioTrecho = null;
  }

  void _abrirTrecho() {
    if (_emFoco != null && !_pausado) _inicioTrecho = _agora();
  }

  void _fecharTrecho() {
    final inicio = _inicioTrecho;
    final id = _emFoco;
    if (inicio == null || id == null) return;
    _acumulado[id] =
        (_acumulado[id] ?? Duration.zero) + _agora().difference(inicio);
    _inicioTrecho = null;
  }
}
