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
    """Noite, ainda não estudou hoje e tem sequência ativa (aluno sem meta diária)."""
    return _sortear([
        ("Sua sequência está em risco! 🔥", f"Você está há {dias} dias estudando. Não deixe a chama apagar hoje!"),
        ("Ei, a ofensiva! 🔥", f"{dias} dias seguidos de estudo... vai jogar isso fora? Revise um flashcard!"),
        ("Falta pouco pra acabar o dia ⏳", f"Sua sequência de {dias} dias depende de você. Bastam 2 minutos!"),
    ])


def sequencia_em_risco_com_meta(dias):
    """Noite, sequência em risco, aluno com meta diária e uma sessão em andamento."""
    return _sortear([
        ("Sua sequência está em risco! 🔥", f"Conclua a sessão e bata a meta de hoje para manter seus {dias} dias seguidos!"),
        ("Quase lá! 🎯", f"Sua sequência de {dias} dias depende da meta de hoje. Termine a sessão para ela contar!"),
    ])


def sequencia_e_meta(dias, faltam):
    """Noite, sequência em risco E meta diária pendente: um aviso só, com as duas coisas."""
    return _sortear([
        ("Sequência e meta em jogo! 🔥🎯", f"{dias} dias seguidos e faltam {faltam} min pra meta de hoje. Uma sessão resolve as duas!"),
        ("Hoje ainda dá tempo ⏳", f"Sua sequência de {dias} dias está em risco e a meta pede mais {faltam} min. Bora fechar o dia?"),
    ])


def sequencia_ultima_chance(dias, faltam_meta=None):
    """Perto da meia-noite (cobrança máxima). Cita a meta diária se ela ainda estiver pendente."""
    titulo, corpo = _sortear([
        ("ÚLTIMA CHANCE! 🚨", f"Sua sequência de {dias} dias acaba à meia-noite. Estude agora!"),
        ("Sério, é agora ou nunca 😱", f"Faltam poucas horas e seus {dias} dias de sequência estão por um fio!"),
    ])
    if faltam_meta:
        corpo += f" E a meta de hoje ainda pede {faltam_meta} min."
    return titulo, corpo


def meta_diaria_pendente(faltam):
    """Noite, meta diária definida e ainda não cumprida (pressão leve)."""
    return _sortear([
        ("Sua meta de hoje tá te olhando 🎯", f"Faltam só {faltam} min pra bater a meta. Dá pra fechar antes de dormir!"),
        ("Quase lá! 💪", f"Mais {faltam} min de estudo e a meta de hoje está cumprida. Vai deixar escapar?"),
        ("A meta não se cumpre sozinha 😅", f"Ainda faltam {faltam} min pra meta de hoje. Uma sessão curta resolve!"),
    ])


def meta_semanal_longe(estudados, meta, faltam, por_dia):
    """Fim de semana, meta semanal bem abaixo da metade (pressão leve)."""
    return _sortear([
        ("Fim de semana decisivo 📆", f"Você fez {estudados} de {meta} min na semana. Faltam {faltam}: uns {por_dia} min por dia e você fecha!"),
        ("Bora recuperar a semana? 🚀", f"Sua meta semanal está em {estudados} de {meta} min. Com {por_dia} min por dia até domingo, ainda dá!"),
    ])


def teste():
    return ("Notificação de teste 🔔", "Se você está vendo isso, as notificações do Study Mind estão funcionando!")