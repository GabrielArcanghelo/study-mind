"""
Cálculo do coeficiente de domínio de um assunto para um aluno.

Duas fontes de evidência, ambas já salvas pelo sistema:
  - revisões de flashcard  -> taxa de acerto (qualidade >= 3 conta como acerto)
  - tentativas de questionário -> média das pontuações (0 a 100)

Regra de combinação:
  - só tem flashcard OU só tem questionário -> usa a única fonte disponível
  - tem os dois -> média simples das duas (peso 50/50)

O DECAIMENTO por tempo sem estudar NÃO é gravado no banco. O valor salvo em
dominio_assunto é sempre o coeficiente "no momento em que o aluno estudou".
A penalidade por abandono é aplicada na hora de LER (dashboard), porque o
tempo passa mesmo quando ninguém faz requisição.
"""


from sqlalchemy import func

from ..extensions import db
from ..utils import datas as utils_datas
from ..models import (
    Flashcard, RevisaoFlashcard, Questionario,
    TentativaQuestionario, RespostaQuestionario, DominioAssunto,
)

QUALIDADE_MINIMA_ACERTO = 3   # na escala 0-5 do SM-2, 3 ou mais = "lembrei"
DIAS_PARA_ZERAR = 30          # sem estudar por 30 dias, o coeficiente chega a zero


def aplicar_decaimento(coeficiente, ultima_vez_estudado, agora=None):
    """Reduz linearmente o coeficiente conforme os dias sem estudar o assunto."""
    if ultima_vez_estudado is None:
        return 0.0

    agora = agora or utils_datas.agora_utc()
    dias_parado = max(0, (agora - ultima_vez_estudado).days)
    fator = max(0.0, 1 - dias_parado / DIAS_PARA_ZERAR)

    return float(coeficiente) * fator


def atualizar_dominio(id_usuario, id_assunto):
    """
    Recalcula e grava o coeficiente do par (aluno, assunto) a partir de TODO
    o histórico, em vez de ir somando incrementos.

    NÃO faz commit: quem chama já está no meio de uma transação e faz o
    commit uma vez só, no final.
    """
    # ---- Flashcards: revisões feitas nos flashcards deste assunto ----
    base_revisoes = (
        db.session.query(func.count(RevisaoFlashcard.id))
        .select_from(RevisaoFlashcard)
        .join(Flashcard, RevisaoFlashcard.id_flashcard == Flashcard.id)
        .filter(Flashcard.id_assunto == id_assunto)
    )
    total_revisoes = base_revisoes.scalar() or 0
    acertos_revisoes = base_revisoes.filter(RevisaoFlashcard.qualidade >= QUALIDADE_MINIMA_ACERTO).scalar() or 0

    ultima_revisao = (
        db.session.query(func.max(RevisaoFlashcard.revisado_em))
        .select_from(RevisaoFlashcard)
        .join(Flashcard, RevisaoFlashcard.id_flashcard == Flashcard.id)
        .filter(Flashcard.id_assunto == id_assunto)
        .scalar()
    )

    # ---- Questionários: tentativas DESTE aluno nos questionários do assunto ----
    media_pontuacao = (
        db.session.query(func.avg(TentativaQuestionario.pontuacao))
        .select_from(TentativaQuestionario)
        .join(Questionario, TentativaQuestionario.id_questionario == Questionario.id)
        .filter(Questionario.id_assunto == id_assunto, TentativaQuestionario.id_usuario == id_usuario)
        .scalar()
    )

    base_respostas = (
        db.session.query(func.count(RespostaQuestionario.id))
        .select_from(RespostaQuestionario)
        .join(TentativaQuestionario, RespostaQuestionario.id_tentativa == TentativaQuestionario.id)
        .join(Questionario, TentativaQuestionario.id_questionario == Questionario.id)
        .filter(Questionario.id_assunto == id_assunto, TentativaQuestionario.id_usuario == id_usuario)
    )
    total_respostas = base_respostas.scalar() or 0
    acertos_respostas = base_respostas.filter(RespostaQuestionario.correta.is_(True)).scalar() or 0

    ultima_tentativa = (
        db.session.query(func.max(TentativaQuestionario.concluido_em))
        .select_from(TentativaQuestionario)
        .join(Questionario, TentativaQuestionario.id_questionario == Questionario.id)
        .filter(Questionario.id_assunto == id_assunto, TentativaQuestionario.id_usuario == id_usuario)
        .scalar()
    )

    # ---- Combina as fontes disponíveis ----
    taxas = []
    if total_revisoes:
        taxas.append(acertos_revisoes / total_revisoes)
    if media_pontuacao is not None:
        taxas.append(float(media_pontuacao) / 100)

    if not taxas:
        return None  # ainda não há nenhuma evidência de estudo neste assunto

    coeficiente = round(sum(taxas) / len(taxas) * 100, 2)

    datas = [d for d in (ultima_revisao, ultima_tentativa) if d is not None]
    ultima_vez = max(datas) if datas else utils_datas.agora_utc()

    # ---- Upsert: cria a linha na primeira vez, atualiza nas seguintes ----
    registro = DominioAssunto.query.filter_by(id_usuario=id_usuario, id_assunto=id_assunto).first()
    if registro is None:
        registro = DominioAssunto(id_usuario=id_usuario, id_assunto=id_assunto)
        db.session.add(registro)

    registro.coeficiente_dominio = coeficiente
    registro.total_interacoes = total_revisoes + total_respostas
    registro.interacoes_corretas = acertos_revisoes + acertos_respostas
    registro.ultima_vez_estudado = ultima_vez

    return registro