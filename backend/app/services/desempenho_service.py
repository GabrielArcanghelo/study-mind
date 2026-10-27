"""
Desempenho × tempo de resposta (Bloco 16).

Cruza o acerto de cada resposta com o tempo que o aluno levou:
- questão: tempo em foco até a última escolha da alternativa; acerto = correta;
- flashcard: tempo até "Mostrar resposta" (tempo de lembrar); acerto = qualidade >= 3.

Respostas sem tempo (anteriores ao Bloco 16) ficam fora dos cálculos e só
entram na contagem excluidas_sem_tempo. As semanas vão de segunda a domingo
no dia do aluno (UTC-3), como nas metas. O "tempo típico" é a mediana, e não a
média: uma única questão esquecida aberta por 10 minutos puxaria a média para
cima, mas quase não mexe na mediana.
"""

import statistics
from datetime import timedelta

from ..extensions import db
from ..models import (
    Assunto, Flashcard, Materia, Questionario, RespostaQuestionario,
    RevisaoFlashcard, TentativaQuestionario,
)
from ..utils import datas
from ..utils.dificuldade import NIVEIS_DIFICULDADE

PERIODOS_SEMANAS = (4, 8, 12)
SEMANAS_PADRAO = 8
TIPOS = ("questoes", "flashcards")
DIFICULDADE_NAO_INFORMADA = "nao_informada"   # registros anteriores ao Bloco 15 (NULL)
MINIMO_RESPOSTAS = 5                          # abaixo disso: "poucos dados"

# Mesma fronteira do SM-2 em routes/flashcards.py: qualidade < 3 reinicia a
# progressão do card ("não lembrei"); 3 ou mais conta como acerto.
QUALIDADE_MINIMA_ACERTO = 3

# (código, mínimo, máximo) em segundos inteiros. O limite fica na faixa de
# baixo: 10 s é "até 10 s", 11 s já é "10 a 30 s". None = sem teto.
FAIXAS = (
    ("ate_10", 0, 10),
    ("10_a_30", 11, 30),
    ("30_a_60", 31, 60),
    ("mais_de_60", 61, None),
)


def ler_filtros(args):
    """
    Lê os filtros da query string. Devolve (filtros, None) ou (None, erro).
    Ausente = padrão (8 semanas; todas as matérias, tipos e dificuldades).
    """
    semanas = args.get("semanas", str(SEMANAS_PADRAO))
    if semanas not in {str(n) for n in PERIODOS_SEMANAS}:
        return None, "O parâmetro semanas deve ser 4, 8 ou 12."

    materia = args.get("materia")
    if materia is not None and not materia.isdigit():
        return None, "O parâmetro materia deve ser o id de uma matéria."

    tipo = args.get("tipo")
    if tipo is not None and tipo not in TIPOS:
        return None, "O parâmetro tipo deve ser questoes ou flashcards."

    dificuldade = args.get("dificuldade")
    if dificuldade is not None and dificuldade not in (*NIVEIS_DIFICULDADE, DIFICULDADE_NAO_INFORMADA):
        return None, "O parâmetro dificuldade deve ser facil, medio, dificil ou nao_informada."

    return {
        "semanas": int(semanas),
        "materia": int(materia) if materia is not None else None,
        "tipo": tipo,
        "dificuldade": dificuldade,
    }, None


def _filtrar_dificuldade(consulta, coluna, dificuldade):
    if dificuldade is None:
        return consulta
    if dificuldade == DIFICULDADE_NAO_INFORMADA:
        return consulta.filter(coluna.is_(None))
    return consulta.filter(coluna == dificuldade)


def _respostas_questoes(id_usuario, filtros, inicio, fim):
    consulta = (
        db.session.query(
            TentativaQuestionario.concluido_em,
            RespostaQuestionario.tempo_resposta_segundos,
            RespostaQuestionario.correta,
        )
        .select_from(RespostaQuestionario)
        .join(TentativaQuestionario, RespostaQuestionario.id_tentativa == TentativaQuestionario.id)
        .join(Questionario, TentativaQuestionario.id_questionario == Questionario.id)
        .join(Assunto, Questionario.id_assunto == Assunto.id)
        .filter(
            TentativaQuestionario.id_usuario == id_usuario,
            TentativaQuestionario.concluido_em >= inicio,
            TentativaQuestionario.concluido_em < fim,
        )
    )
    if filtros["materia"] is not None:
        consulta = consulta.filter(Assunto.materias_id == filtros["materia"])
    consulta = _filtrar_dificuldade(consulta, Questionario.dificuldade, filtros["dificuldade"])
    return [(instante, tempo, bool(correta)) for instante, tempo, correta in consulta.all()]


def _respostas_flashcards(id_usuario, filtros, inicio, fim):
    consulta = (
        db.session.query(
            RevisaoFlashcard.revisado_em,
            RevisaoFlashcard.tempo_resposta_segundos,
            RevisaoFlashcard.qualidade,
        )
        .select_from(RevisaoFlashcard)
        .join(Flashcard, RevisaoFlashcard.id_flashcard == Flashcard.id)
        .join(Assunto, Flashcard.id_assunto == Assunto.id)
        .join(Materia, Assunto.materias_id == Materia.id)
        .filter(
            Materia.usuario_id == id_usuario,
            RevisaoFlashcard.revisado_em >= inicio,
            RevisaoFlashcard.revisado_em < fim,
        )
    )
    if filtros["materia"] is not None:
        consulta = consulta.filter(Materia.id == filtros["materia"])
    consulta = _filtrar_dificuldade(consulta, Flashcard.dificuldade, filtros["dificuldade"])
    return [
        (instante, tempo, qualidade >= QUALIDADE_MINIMA_ACERTO)
        for instante, tempo, qualidade in consulta.all()
    ]


def _codigo_da_faixa(segundos):
    for codigo, _minimo, maximo in FAIXAS:
        if maximo is None or segundos <= maximo:
            return codigo


def _resumo(respostas, com_mediana=False):
    """Totais de uma lista de (segundos, acertou). Abaixo do mínimo, sem taxa nem mediana."""
    total = len(respostas)
    acertos = sum(1 for _segundos, acertou in respostas if acertou)
    poucos_dados = total < MINIMO_RESPOSTAS
    resumo = {
        "total": total,
        "acertos": acertos,
        "taxa_acerto": None if poucos_dados else round(acertos / total * 100, 1),
        "poucos_dados": poucos_dados,
    }
    if com_mediana:
        resumo["mediana_segundos"] = (
            None if poucos_dados else statistics.median(segundos for segundos, _acertou in respostas)
        )
    return resumo


def calcular_desempenho(id_usuario, filtros):
    hoje = datas.hoje_aluno()
    segunda_atual = hoje - timedelta(days=hoje.weekday())
    primeira_segunda = segunda_atual - timedelta(weeks=filtros["semanas"] - 1)
    inicio = datas.inicio_do_dia_utc(primeira_segunda)
    fim = datas.inicio_do_dia_utc(segunda_atual + timedelta(days=7))  # fim da semana atual

    respostas = []
    if filtros["tipo"] in (None, "questoes"):
        respostas += _respostas_questoes(id_usuario, filtros, inicio, fim)
    if filtros["tipo"] in (None, "flashcards"):
        respostas += _respostas_flashcards(id_usuario, filtros, inicio, fim)

    com_tempo = [(instante, tempo, acertou) for instante, tempo, acertou in respostas if tempo is not None]

    por_faixa = {codigo: [] for codigo, _minimo, _maximo in FAIXAS}
    por_semana = [[] for _ in range(filtros["semanas"])]
    for instante, tempo, acertou in com_tempo:
        por_faixa[_codigo_da_faixa(tempo)].append((tempo, acertou))
        # A semana vem do dia do aluno (UTC-3), não do dia em UTC.
        dia = datas.para_horario_aluno(instante).date()
        por_semana[(dia - primeira_segunda).days // 7].append((tempo, acertou))

    return {
        "filtros": filtros,
        "periodo": {"inicio": primeira_segunda.isoformat(), "fim": hoje.isoformat()},
        "minimo_respostas": MINIMO_RESPOSTAS,
        "total_respostas": len(com_tempo),
        "excluidas_sem_tempo": len(respostas) - len(com_tempo),
        "geral": _resumo([(tempo, acertou) for _instante, tempo, acertou in com_tempo], com_mediana=True),
        "faixas": [
            {"faixa": codigo, "segundos_min": minimo, "segundos_max": maximo, **_resumo(por_faixa[codigo])}
            for codigo, minimo, maximo in FAIXAS
        ],
        "semanas": [
            {"inicio": (primeira_segunda + timedelta(weeks=indice)).isoformat(),
             **_resumo(respostas_semana, com_mediana=True)}
            for indice, respostas_semana in enumerate(por_semana)
        ],
    }
