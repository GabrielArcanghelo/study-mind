"""
Tempo de resposta enviado pelo app (Bloco 16), igual para flashcards e questões.

O app já limita cada tempo a 10 minutos (um aluno que larga a questão aberta
não deve distorcer a mediana); aqui o back-end confere esse mesmo teto.
"""

TEMPO_MAXIMO_SEGUNDOS = 600  # 10 min

MENSAGEM_TEMPO_INVALIDO = (
    f"O campo tempo_resposta_segundos deve ser um número inteiro de 0 a {TEMPO_MAXIMO_SEGUNDOS}."
)


def validar_tempo_resposta(valor):
    """
    Devolve (segundos, None) ou (None, mensagem de erro).
    Ausente (None) é aceito: a resposta só fica sem tempo.
    """
    if valor is None:
        return None, None
    # bool é subclasse de int em Python: sem esse teste, true viraria 1 segundo.
    if isinstance(valor, bool) or not isinstance(valor, int) or not 0 <= valor <= TEMPO_MAXIMO_SEGUNDOS:
        return None, MENSAGEM_TEMPO_INVALIDO
    return valor, None
