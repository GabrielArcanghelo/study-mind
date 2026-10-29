/// Utilitários de texto.
abstract final class Texto {
  static const _semAcento = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };

  /// Chave para comparar nomes de assunto, igual à `normalizar_nome` do
  /// back-end (`pdf_assuntos_service.py`): ignora maiúsculas, acentos,
  /// espaços nas pontas e espaços repetidos no meio.
  ///
  /// `"  Frações "` e `"fracoes"` viram a mesma chave.
  static String chaveDeComparacao(String nome) {
    final minusculo = nome.toLowerCase();
    final semAcento = StringBuffer();
    for (final letra in minusculo.split('')) {
      semAcento.write(_semAcento[letra] ?? letra);
    }
    return semAcento.toString().trim().split(RegExp(r'\s+')).join(' ');
  }
}
