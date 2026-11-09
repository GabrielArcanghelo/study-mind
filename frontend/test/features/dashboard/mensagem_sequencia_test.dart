import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/features/dashboard/data/models/sequencia.dart';
import 'package:study_mind/features/dashboard/presentation/widgets/cartao_sequencia.dart';

Sequencia _sequencia({
  int atual = 0,
  bool estudouHoje = false,
  bool emRisco = false,
  RegraSequencia regra = RegraSequencia.atividade,
}) => Sequencia(
  atual: atual,
  maior: 7,
  estudouHoje: estudouHoje,
  emRisco: emRisco,
  regra: regra,
);

void main() {
  group('regra de atividade (sem meta diária)', () {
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
  });

  group('regra da meta diária', () {
    test('já bateu a meta hoje', () {
      expect(
        mensagemDaSequencia(
          _sequencia(
            atual: 3,
            estudouHoje: true,
            regra: RegraSequencia.metaDiaria,
          ),
        ),
        'Você bateu sua meta de hoje. Continue assim!',
      );
    });

    test('em risco pede para bater a meta de hoje', () {
      expect(
        mensagemDaSequencia(
          _sequencia(atual: 4, emRisco: true, regra: RegraSequencia.metaDiaria),
        ),
        'Bata sua meta de hoje para não perder sua sequência de 4 dias.',
      );
      expect(
        mensagemDaSequencia(
          _sequencia(atual: 1, emRisco: true, regra: RegraSequencia.metaDiaria),
        ),
        'Bata sua meta de hoje para não perder sua sequência de 1 dia.',
      );
    });

    test('sequência zerada convida a bater a meta diária', () {
      expect(
        mensagemDaSequencia(_sequencia(regra: RegraSequencia.metaDiaria)),
        'Bata sua meta diária para começar uma sequência.',
      );
    });
  });
}
