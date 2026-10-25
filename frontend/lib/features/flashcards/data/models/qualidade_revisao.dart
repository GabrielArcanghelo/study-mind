/// Botões de avaliação da revisão e o valor SM-2 (0 a 5) enviado ao back-end.
///
/// Usamos 4 dos 6 valores, como no Anki: mais simples para o aluno. Os
/// valores 1 e 2 seriam também "errei", e para o SM-2 todo valor abaixo de 3
/// tem o mesmo efeito no agendamento (o card volta amanhã).
enum QualidadeRevisao {
  naoLembrei(0, 'Não lembrei'),
  dificil(3, 'Difícil'),
  bom(4, 'Bom'),
  facil(5, 'Fácil');

  const QualidadeRevisao(this.valor, this.rotulo);

  final int valor;
  final String rotulo;

  /// Para o back-end, qualidade ≥ 3 é acerto (conta para o domínio).
  bool get lembrou => valor >= 3;
}
