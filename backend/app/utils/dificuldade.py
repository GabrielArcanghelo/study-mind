"""
Nível de dificuldade da geração por IA (flashcards e questionários).

Os três níveis seguem a Taxonomia de Bloom: quanto mais alto o nível, mais
elaborado é o processo mental exigido do aluno. A descrição de cada nível vai
dentro da instrução enviada ao Gemini.
"""

NIVEIS_DIFICULDADE = ("facil", "medio", "dificil")
DIFICULDADE_PADRAO = "medio"

DESCRICAO_BLOOM = {
    "facil": "fácil — nível de lembrar e compreender (Taxonomia de Bloom): "
             "definições e conceitos, perguntas diretas sobre o que o aluno precisa lembrar e entender.",
    "medio": "médio — nível de aplicar (Taxonomia de Bloom): "
             "o aluno precisa resolver situações e usar o conceito na prática.",
    "dificil": "difícil — nível de analisar e avaliar (Taxonomia de Bloom): "
               "o aluno precisa comparar, justificar e identificar erros.",
}

MENSAGEM_DIFICULDADE_INVALIDA = "O campo dificuldade deve ser facil, medio ou dificil."


def validar_dificuldade(valor):
    """
    Devolve (nivel, None) ou (None, mensagem de erro).
    Ausente (None) vira o padrão. Só aceita as strings exatas em minúsculas.
    """
    if valor is None:
        return DIFICULDADE_PADRAO, None
    if isinstance(valor, str) and valor in NIVEIS_DIFICULDADE:
        return valor, None
    return None, MENSAGEM_DIFICULDADE_INVALIDA
