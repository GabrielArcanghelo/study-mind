import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/features/dashboard/data/models/sequencia.dart';
import 'package:study_mind/features/dashboard/presentation/widgets/cartao_sequencia.dart';

Sequencia _sequencia({
  int atual = 0,
  bool estudouHoje = false,
  bool emRisco = false,
}) => Sequencia(
  atual: atual,
  maior: 7,
  estudouHoje: estudouHoje,
  emRisco: emRisco,
);

void main() {
  test('já estudou hoje', () {
    expect(
      mensagemDaSequencia(_sequencia(atual: 3, estudouHoje: true)),
      'Você já estudou hoje. Continue assim!',
    );
  });

  test('em risco cita os dias, no singular e no plural', () {
    expect(
      mensagemDaSequencia(_sequencia(atual: 4, emRisco: true)),
      'Estude hoje para não perder sua sequência de 4 dias.',
    );
    expect(
      mensagemDaSequencia(_sequencia(atual: 1, emRisco: true)),
      'Estude hoje para não perder sua sequência de 1 dia.',
    );
  });

  test('sequência zerada convida a começar', () {
    expect(
      mensagemDaSequencia(_sequencia()),
      contains('começar uma sequência'),
    );
  });
}
