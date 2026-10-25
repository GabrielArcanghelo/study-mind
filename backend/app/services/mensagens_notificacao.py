"""
Textos das notificações, no estilo Duolingo: ora motivando, ora cobrando.

Cada tipo tem várias variações sorteadas ao acaso, para o aluno não receber
sempre a mesma frase (mensagem repetida vira ruído e é ignorada).
Cada função devolve (titulo, corpo).

Tom: insistente e bem-humorado, nunca ofensivo ou humilhante.
"""

import random


def _sortear(opcoes):
    return random.choice(opcoes)


def lembrete_sessao(titulo_sessao, minutos):
    """Antes da sessão começar (motivação)."""
    return _sortear([
        ("Hora de estudar chegando! 📚", f"'{titulo_sessao}' começa em {minutos} min. Bora se preparar?"),
        ("Seu futuro eu agradece 💪", f"Em {minutos} min você tem '{titulo_sessao}'. Separe o material!"),
        ("Foco total em breve 🎯", f"'{titulo_sessao}' começa em {minutos} min. Já tá com a água e o caderno?"),
    ])


def sessao_atrasada(titulo_sessao):
    """Passou do horário e a sessão não foi iniciada (cobrança leve)."""
    return _sortear([
        ("Ei, cadê você? 👀", f"'{titulo_sessao}' já devia ter começado. Ainda dá tempo, bora!"),
        ("Os flashcards estão te esperando 🥺", f"Sua sessão '{titulo_sessao}' está atrasada. Só 5 minutinhos já ajudam."),
        ("Não deixa pra depois! ⏰", f"'{titulo_sessao}' estava marcada e nada de começar. Abre o app e inicia!"),
    ])


def sessao_perdida(titulo_sessao):
    """A sessão acabou sem ser iniciada (cobrança firme)."""
    return _sortear([
        ("Sessão perdida 😬", f"'{titulo_sessao}' passou e você não estudou. Reagende e volte pro jogo!"),
        ("Foi-se o horário... 😢", f"Você faltou em '{titulo_sessao}'. Sem drama: marque outra agora."),
    ])


def sequencia_em_risco(dias):
    """Noite, ainda não estudou hoje e tem sequência ativa."""
    return _sortear([
        ("Sua sequência está em risco! 🔥", f"Você está há {dias} dias estudando. Não deixe a chama apagar hoje!"),
        ("Ei, a ofensiva! 🔥", f"{dias} dias seguidos de estudo... vai jogar isso fora? Revise um flashcard!"),
        ("Falta pouco pra acabar o dia ⏳", f"Sua sequência de {dias} dias depende de você. Bastam 2 minutos!"),
    ])


def sequencia_ultima_chance(dias):
    """Perto da meia-noite (cobrança máxima)."""
    return _sortear([
        ("ÚLTIMA CHANCE! 🚨", f"Sua sequência de {dias} dias acaba à meia-noite. Estude agora!"),
        ("Sério, é agora ou nunca 😱", f"Faltam poucas horas e seus {dias} dias de sequência estão por um fio!"),
    ])


def teste():
    return ("Notificação de teste 🔔", "Se você está vendo isso, as notificações do Study Mind estão funcionando!")