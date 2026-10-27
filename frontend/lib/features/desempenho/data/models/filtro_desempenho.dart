import '../../../../core/theme/dificuldade.dart';

/// Tipo de resposta. Sem tipo (`null` no filtro) = questões e flashcards.
enum TipoResposta {
  questoes('questoes', 'Questões'),
  flashcards('flashcards', 'Flashcards');

  const TipoResposta(this.valorApi, this.rotulo);

  final String valorApi;
  final String rotulo;
}

/// Dificuldade no filtro: os três níveis e "não informada" (itens criados
/// antes do Bloco 15, que têm a dificuldade `null` no banco).
enum FiltroDificuldade {
  facil(Dificuldade.facil),
  medio(Dificuldade.medio),
  dificil(Dificuldade.dificil),
  naoInformada(null);

  const FiltroDificuldade(this.dificuldade);

  final Dificuldade? dificuldade;

  String get valorApi => dificuldade?.valorApi ?? 'nao_informada';
  String get rotulo => rotuloDaDificuldade(dificuldade);
}

/// Filtros da tela de desempenho. Vivem na **URL**
/// (`?semanas=&materia=&tipo=&dificuldade=`, os mesmos nomes da API) e por
/// isso sobrevivem ao F5. Tem igualdade por valor, para servir de argumento
/// de `family`.
class FiltroDesempenho {
  const FiltroDesempenho({
    this.semanas = semanasPadrao,
    this.materiaId,
    this.tipo,
    this.dificuldade,
  });

  static const periodos = [4, 8, 12];
  static const semanasPadrao = 8;

  /// Lê os parâmetros da URL. Um valor inválido (link digitado à mão) é
  /// ignorado e volta ao padrão, em vez de virar erro.
  factory FiltroDesempenho.daQuery(Map<String, String> query) {
    final semanas = int.tryParse(query['semanas'] ?? '');
    final materiaId = int.tryParse(query['materia'] ?? '');
    return FiltroDesempenho(
      semanas: periodos.contains(semanas) ? semanas! : semanasPadrao,
      materiaId: materiaId != null && materiaId > 0 ? materiaId : null,
      tipo: TipoResposta.values
          .where((tipo) => tipo.valorApi == query['tipo'])
          .firstOrNull,
      dificuldade: FiltroDificuldade.values
          .where((nivel) => nivel.valorApi == query['dificuldade'])
          .firstOrNull,
    );
  }

  final int semanas;
  final int? materiaId;
  final TipoResposta? tipo;
  final FiltroDificuldade? dificuldade;

  /// `true` quando algo difere do padrão.
  bool get temFiltrosAtivos =>
      semanas != semanasPadrao ||
      materiaId != null ||
      tipo != null ||
      dificuldade != null;

  /// Parâmetros da URL e da API. O que é padrão não vai.
  Map<String, String> paraQuery() => {
    if (semanas != semanasPadrao) 'semanas': '$semanas',
    if (materiaId != null) 'materia': '$materiaId',
    if (tipo != null) 'tipo': tipo!.valorApi,
    if (dificuldade != null) 'dificuldade': dificuldade!.valorApi,
  };

  /// Cópia com campos trocados. Os `sem...` limpam o campo (não dá para
  /// distinguir "não mudar" de "limpar" só com `null`).
  FiltroDesempenho copiarCom({
    int? semanas,
    int? materiaId,
    bool semMateria = false,
    TipoResposta? tipo,
    bool semTipo = false,
    FiltroDificuldade? dificuldade,
    bool semDificuldade = false,
  }) => FiltroDesempenho(
    semanas: semanas ?? this.semanas,
    materiaId: semMateria ? null : (materiaId ?? this.materiaId),
    tipo: semTipo ? null : (tipo ?? this.tipo),
    dificuldade: semDificuldade ? null : (dificuldade ?? this.dificuldade),
  );

  @override
  bool operator ==(Object other) =>
      other is FiltroDesempenho &&
      other.semanas == semanas &&
      other.materiaId == materiaId &&
      other.tipo == tipo &&
      other.dificuldade == dificuldade;

  @override
  int get hashCode => Object.hash(semanas, materiaId, tipo, dificuldade);
}
