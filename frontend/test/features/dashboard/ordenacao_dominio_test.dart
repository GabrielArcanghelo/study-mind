import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/utils/datas.dart';
import 'package:study_mind/features/dashboard/data/models/dominio.dart';
import 'package:study_mind/features/dashboard/data/models/sequencia.dart';
import 'package:study_mind/features/dashboard/data/ordenacao_dominio.dart';
import 'package:study_mind/features/metas/data/models/metas.dart';

typedef _Item = ({String nome, double? coeficiente});

List<String> _ordenar(List<_Item> itens) => ordenarPorDominio(
  itens,
  coeficiente: (item) => item.coeficiente,
  nome: (item) => item.nome,
).map((item) => item.nome).toList();

DominioAssunto _assunto(int id, String nome, double? coeficiente) =>
    DominioAssunto(
      id: id,
      nome: nome,
      estudado: coeficiente != null,
      coeficiente: coeficiente,
    );

DominioMateria _materia(
  int id,
  String nome,
  double? media,
  List<DominioAssunto> assuntos,
) => DominioMateria(
  id: id,
  nome: nome,
  coeficienteMedio: media,
  assuntosEstudados: assuntos.where((a) => a.estudado).length,
  totalAssuntos: assuntos.length,
  assuntos: assuntos,
);

void main() {
  group('ordenarPorDominio', () {
    test('do menor coeficiente para o maior', () {
      expect(
        _ordenar([
          (nome: 'Alta', coeficiente: 90),
          (nome: 'Baixa', coeficiente: 10),
          (nome: 'Média', coeficiente: 50),
        ]),
        ['Baixa', 'Média', 'Alta'],
      );
    });

    test(
      'não estudados (null) ficam no final, mesmo com coeficiente 0 antes',
      () {
        expect(
          _ordenar([
            (nome: 'Nunca estudado', coeficiente: null),
            (nome: 'Alta', coeficiente: 90),
            (nome: 'Zerado pelo decaimento', coeficiente: 0),
          ]),
          ['Zerado pelo decaimento', 'Alta', 'Nunca estudado'],
        );
      },
    );

    test('o nome desempata, sem diferenciar maiúsculas', () {
      expect(
        _ordenar([
          (nome: 'química', coeficiente: 40),
          (nome: 'Biologia', coeficiente: 40),
          (nome: 'zoologia', coeficiente: null),
          (nome: 'Artes', coeficiente: null),
        ]),
        ['Biologia', 'química', 'Artes', 'zoologia'],
      );
    });

    test('não altera a lista original e aceita lista vazia', () {
      final original = <_Item>[
        (nome: 'B', coeficiente: 90),
        (nome: 'A', coeficiente: 10),
      ];
      _ordenar(original);
      expect(original.map((item) => item.nome), ['B', 'A']);
      expect(_ordenar([]), isEmpty);
    });
  });

  test('ordenarDashboard ordena matérias e os assuntos de cada uma', () {
    const sequencia = Sequencia(
      atual: 0,
      maior: 0,
      estudouHoje: false,
      emRisco: false,
    );
    const metas = ProgressoMetas(
      diaria: ProgressoMeta(minutosEstudados: 0),
      semanal: ProgressoMeta(minutosEstudados: 0),
      inicioSemana: DataCalendario(2026, 10, 12),
    );
    final dashboard = Dashboard(
      sequencia: sequencia,
      metas: metas,
      materias: [
        _materia(1, 'Física', null, [_assunto(10, 'Óptica', null)]),
        _materia(2, 'Matemática', 80, [
          _assunto(20, 'Equações', null),
          _assunto(21, 'Frações', 95),
          _assunto(22, 'Álgebra', 65),
        ]),
        _materia(3, 'Química', 30, [_assunto(30, 'Átomos', 30)]),
      ],
    );

    final ordenado = ordenarDashboard(dashboard);

    expect(ordenado.materias.map((m) => m.nome), [
      'Química',
      'Matemática',
      'Física',
    ]);
    expect(ordenado.materia(2)!.assuntos.map((a) => a.nome), [
      'Álgebra',
      'Frações',
      'Equações',
    ]);
    expect(identical(ordenado.sequencia, sequencia), isTrue);
    expect(identical(ordenado.metas, metas), isTrue);
  });
}
