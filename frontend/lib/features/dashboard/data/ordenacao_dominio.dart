import 'models/dominio.dart';

/// Ordena para o aluno ver primeiro o que mais precisa estudar:
/// 1. do **menor** coeficiente para o maior;
/// 2. itens ainda não estudados (coeficiente `null`) no **final**;
/// 3. o **nome** desempata (sem diferenciar maiúsculas de minúsculas).
///
/// Função pura e genérica: serve para matérias e para assuntos.
/// Devolve uma lista nova; a original não é alterada.
List<T> ordenarPorDominio<T>(
  Iterable<T> itens, {
  required double? Function(T item) coeficiente,
  required String Function(T item) nome,
}) {
  int comparar(T a, T b) {
    final coeficienteA = coeficiente(a);
    final coeficienteB = coeficiente(b);
    if (coeficienteA != coeficienteB) {
      if (coeficienteA == null) return 1;
      if (coeficienteB == null) return -1;
      final porCoeficiente = coeficienteA.compareTo(coeficienteB);
      if (porCoeficiente != 0) return porCoeficiente;
    }
    return nome(a).toLowerCase().compareTo(nome(b).toLowerCase());
  }

  return itens.toList()..sort(comparar);
}

/// Aplica [ordenarPorDominio] às matérias e aos assuntos de cada uma.
Dashboard ordenarDashboard(Dashboard dashboard) {
  final materias = dashboard.materias.map(
    (materia) => materia.copiarCom(
      assuntos: ordenarPorDominio(
        materia.assuntos,
        coeficiente: (assunto) => assunto.coeficiente,
        nome: (assunto) => assunto.nome,
      ),
    ),
  );
  return Dashboard(
    sequencia: dashboard.sequencia,
    metas: dashboard.metas,
    materias: ordenarPorDominio(
      materias,
      coeficiente: (materia) => materia.coeficienteMedio,
      nome: (materia) => materia.nome,
    ),
  );
}
