/// Estilo de banca e formato das alternativas na geração de questionários
/// (mesmos valores do back-end: `banca` e `formato_alternativas`).
///
/// Sem banca, a geração é a genérica: 4 alternativas, guiada só pela
/// dificuldade. As bancas conhecidas têm formato próprio, definido pelo
/// back-end; para outra banca, o aluno escolhe o formato.
library;

/// Formato das alternativas de uma banca digitada pelo aluno.
enum FormatoAlternativas {
  quatro('quatro', 'A–D', '4 alternativas (A–D)'),
  cinco('cinco', 'A–E', '5 alternativas (A–E)'),
  certoErrado('certo_errado', 'Certo/Errado', 'itens Certo/Errado');

  const FormatoAlternativas(this.valorApi, this.rotulo, this.descricao);

  /// Texto enviado à API em `formato_alternativas`.
  final String valorApi;
  final String rotulo;
  final String descricao;

  /// Padrão do back-end para uma banca que não está na lista.
  static const padraoOutraBanca = cinco;
}

/// Opções do seletor de banca na folha de gerar questionário.
enum OpcaoBanca {
  nenhuma('Nenhuma (genérico)', null, null),
  cebraspe('Cebraspe', 'Cebraspe', FormatoAlternativas.certoErrado),
  fgv('FGV', 'FGV', FormatoAlternativas.cinco),
  fcc('FCC', 'FCC', FormatoAlternativas.cinco),
  vunesp('Vunesp', 'Vunesp', FormatoAlternativas.cinco),
  cesgranrio('Cesgranrio', 'Cesgranrio', FormatoAlternativas.cinco),
  inep('INEP (ENEM)', 'INEP (ENEM)', FormatoAlternativas.cinco),
  outra('Outra', null, null);

  const OpcaoBanca(this.rotulo, this.nomeApi, this.formato);

  final String rotulo;

  /// Nome enviado em `banca`; `null` em "Nenhuma" e "Outra" (digitada).
  final String? nomeApi;

  /// Formato fixo da banca conhecida (só para informar o aluno).
  final FormatoAlternativas? formato;
}

/// Escolha de estilo enviada na geração. [banca] `null` = genérico.
class EstiloBanca {
  const EstiloBanca({this.banca, this.formato});

  static const generico = EstiloBanca();

  final String? banca;

  /// Só para uma banca fora da lista; nas conhecidas o back-end decide.
  final FormatoAlternativas? formato;

  bool get ehGenerico => banca == null;

  /// Campos do corpo de `POST .../questionarios/gerar` (vazio no genérico).
  Map<String, dynamic> paraApi() => {
    'banca': ?banca,
    'formato_alternativas': ?formato?.valorApi,
  };
}

/// As alternativas de um item Certo/Errado, exatamente como o back-end salva.
const alternativasCertoErrado = ['Certo', 'Errado'];

bool ehCertoErrado(List<String> alternativas) =>
    alternativas.length == 2 &&
    alternativas[0] == alternativasCertoErrado[0] &&
    alternativas[1] == alternativasCertoErrado[1];

/// Letra mostrada antes da alternativa: A, B, C... ou C/E no Certo/Errado.
String letraDaAlternativa(List<String> alternativas, int indice) {
  if (ehCertoErrado(alternativas)) return indice == 0 ? 'C' : 'E';
  return String.fromCharCode(65 + indice);
}
