"""
Rotas de flashcards e da lógica de repetição espaçada (algoritmo SM-2,
o mesmo usado pelo Anki).

POST /materias/<id_materia>/assuntos/<id_assunto>/flashcards/gerar  -> gera flashcards via IA (Gemini)
GET  /materias/<id_materia>/assuntos/<id_assunto>/flashcards        -> lista flashcards do assunto
GET  /flashcards/revisao                                            -> fila de hoje (todos os assuntos do usuário)
POST /flashcards/<id_flashcard>/revisar                             -> aplica o SM-2 a partir da autoavaliação do aluno
"""

from datetime import timedelta

from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity

from ..extensions import db
from ..models import Materia, Assunto, Flashcard, RevisaoFlashcard
from ..services.gemini_service import gerar_flashcards, ErroGeracaoIA, registrar_falha_ia
from ..services.dominio_service import atualizar_dominio
from ..services.streak_service import registrar_atividade
from ..services.uso_ia_service import uso_da_ia
from ..utils import datas
from ..utils.datas import hoje_aluno
from ..utils.dificuldade import validar_dificuldade
from ..utils.limite_ia import limite_ia
from ..utils.tempo_resposta import validar_tempo_resposta
flashcards_bp = Blueprint(
    "flashcards", __name__, url_prefix="/materias/<int:id_materia>/assuntos/<int:id_assunto>/flashcards"
)

# Rotas que não dependem de materia/assunto na URL (fila de revisão e ação de revisar)
# ficam num blueprint separado, sem esse prefixo aninhado.
flashcards_soltos_bp = Blueprint("flashcards_soltos", __name__, url_prefix="/flashcards")


def _buscar_assunto_do_usuario(id_materia, id_assunto, id_usuario):
    """Confirma a cadeia completa: o assunto pertence à matéria, que pertence ao usuário logado."""
    return (
        Assunto.query
        .join(Materia, Assunto.materias_id == Materia.id)
        .filter(Assunto.id == id_assunto, Materia.id == id_materia, Materia.usuario_id == id_usuario)
        .first()
    )


def _buscar_flashcard_do_usuario(id_flashcard, id_usuario):
    """Mesma ideia, mas partindo direto do flashcard (usado na fila de revisão e no endpoint de revisar)."""
    return (
        Flashcard.query
        .join(Assunto, Flashcard.id_assunto == Assunto.id)
        .join(Materia, Assunto.materias_id == Materia.id)
        .filter(Flashcard.id == id_flashcard, Materia.usuario_id == id_usuario)
        .first()
    )


def _salvar_flashcards(gerados, id_assunto, dificuldade):
    flashcards_criados = []
    for item in gerados:
        # Validação defensiva: a IA pode eventualmente devolver um item
        # incompleto. Pulamos esse item em vez de quebrar a geração inteira.
        if not item.get("pergunta") or not item.get("resposta"):
            continue

        flashcard = Flashcard(
            id_assunto=id_assunto,
            pergunta=item["pergunta"],
            resposta=item["resposta"],
            proxima_revisao=hoje_aluno(),
            dificuldade=dificuldade,
        )
        db.session.add(flashcard)
        flashcards_criados.append(flashcard)

    db.session.commit()
    return flashcards_criados


@flashcards_bp.post("/gerar")
@jwt_required()
@limite_ia
def gerar_flashcards_ia(id_materia, id_assunto):
    """
    Pede pro Gemini gerar N flashcards sobre o assunto e já salva todos no
    banco. O aluno não digita pergunta/resposta — só escolhe a quantidade e o
    nível de dificuldade (facil, medio ou dificil; padrão medio).
    """
    id_usuario = int(get_jwt_identity())

    assunto = _buscar_assunto_do_usuario(id_materia, id_assunto, id_usuario)
    if not assunto:
        return jsonify({"erro": "Assunto não encontrado."}), 404

    dados = request.get_json(silent=True) or {}
    quantidade = dados.get("quantidade", 10)

    if not isinstance(quantidade, int) or not (1 <= quantidade <= 30):
        return jsonify({"erro": "O campo quantidade deve ser um inteiro entre 1 e 30."}), 400

    dificuldade, erro = validar_dificuldade(dados.get("dificuldade"))
    if erro:
        return jsonify({"erro": erro}), 400

    # Conta 1 uso da cota diária do aluno (devolvido se a IA falhar).
    try:
        with uso_da_ia(id_usuario):
            gerados = gerar_flashcards(assunto.nome, assunto.descricao, quantidade, dificuldade)
            flashcards_criados = _salvar_flashcards(gerados, id_assunto, dificuldade)
    except ErroGeracaoIA as exc:
        # 502 Bad Gateway: o erro não é do nosso servidor, é de um serviço
        # externo (a API do Gemini) que não respondeu como esperado.
        return jsonify({"erro": registrar_falha_ia("flashcards", exc)}), 502

    return jsonify([
        {
            "id": f.id,
            "pergunta": f.pergunta,
            "resposta": f.resposta,
            "proxima_revisao": f.proxima_revisao.isoformat(),
            "dificuldade": f.dificuldade,
        }
        for f in flashcards_criados
    ]), 201


@flashcards_bp.get("")
@jwt_required()
def listar_flashcards(id_materia, id_assunto):
    id_usuario = int(get_jwt_identity())

    assunto = _buscar_assunto_do_usuario(id_materia, id_assunto, id_usuario)
    if not assunto:
        return jsonify({"erro": "Assunto não encontrado."}), 404

    return jsonify([
        {
            "id": f.id,
            "pergunta": f.pergunta,
            "resposta": f.resposta,
            "proxima_revisao": f.proxima_revisao.isoformat(),
            "repeticoes": f.repeticoes,
            "dificuldade": f.dificuldade,
        }
        for f in assunto.flashcards
    ]), 200


@flashcards_soltos_bp.get("/revisao")
@jwt_required()
def fila_de_revisao():
    """
    A "fila do dia": todos os flashcards do usuário cuja proxima_revisao
    já chegou (hoje ou antes — se o aluno ficou alguns dias sem estudar,
    os atrasados também aparecem aqui, não somem).
    """
    id_usuario = int(get_jwt_identity())

    flashcards = (
        Flashcard.query
        .join(Assunto, Flashcard.id_assunto == Assunto.id)
        .join(Materia, Assunto.materias_id == Materia.id)
        .filter(Materia.usuario_id == id_usuario, Flashcard.proxima_revisao <= hoje_aluno())
        .all()
    )

    return jsonify([
        {
            "id": f.id,
            "pergunta": f.pergunta,
            "resposta": f.resposta,
            "id_assunto": f.id_assunto,
        }
        for f in flashcards
    ]), 200


@flashcards_soltos_bp.post("/<int:id_flashcard>/revisar")
@jwt_required()
def revisar_flashcard(id_flashcard):
    """
    O aluno, depois de tentar lembrar a resposta, se autoavalia de 0 a 5
    (0 = esqueci completamente, 5 = lembrei na hora, sem esforço). É essa
    nota que alimenta o SM-2 e decide quando o flashcard volta a aparecer.

    tempo_resposta_segundos (opcional, 0 a 600) é o tempo de LEMBRAR: da
    pergunta na tela até o aluno tocar em "Mostrar resposta". O tempo lendo a
    resposta e escolhendo a nota não entra.
    """
    id_usuario = int(get_jwt_identity())

    flashcard = _buscar_flashcard_do_usuario(id_flashcard, id_usuario)
    if not flashcard:
        return jsonify({"erro": "Flashcard não encontrado."}), 404

    dados = request.get_json(silent=True) or {}
    qualidade = dados.get("qualidade")

    if qualidade is None or not isinstance(qualidade, int) or not (0 <= qualidade <= 5):
        return jsonify({"erro": "O campo qualidade é obrigatório e deve ser um inteiro de 0 a 5."}), 400

    tempo_resposta, erro = validar_tempo_resposta(dados.get("tempo_resposta_segundos"))
    if erro:
        return jsonify({"erro": erro}), 400

    # ---- Algoritmo SM-2 ----
    #
    # Qualidade < 3 significa "não lembrei direito" — reinicia a progressão:
    # volta pro intervalo mínimo (1 dia) e zera a contagem de repetições
    # corretas seguidas, porque o conhecimento não está consolidado ainda.
    if qualidade < 3:
        flashcard.repeticoes = 0
        flashcard.intervalo_dias = 1
    else:
        # Qualidade >= 3 significa "lembrei" — o intervalo cresce conforme
        # o histórico de acertos seguidos:
        #   1ª vez que acerta: espera 1 dia
        #   2ª vez seguida:    espera 6 dias
        #   da 3ª em diante:   multiplica o intervalo anterior pelo fator de facilidade
        # (é esse crescimento multiplicativo que faz assuntos bem sabidos
        # serem revisados cada vez mais espaçados.)
        if flashcard.repeticoes == 0:
            flashcard.intervalo_dias = 1
        elif flashcard.repeticoes == 1:
            flashcard.intervalo_dias = 6
        else:
            flashcard.intervalo_dias = round(flashcard.intervalo_dias * flashcard.fator_facilidade)

        flashcard.repeticoes += 1

    # O fator de facilidade é ajustado a cada revisão, pra cima quando a
    # resposta foi fácil (qualidade alta) e pra baixo quando foi difícil.
    # A fórmula é a original do algoritmo SM-2 (Piotr Wozniak); o importante
    # é entender a intenção: card fácil -> fator sobe -> intervalos futuros
    # crescem mais rápido; card difícil -> fator cai -> intervalos crescem
    # mais devagar. Nunca deixa o fator cair abaixo de 1.3 (limite do
    # algoritmo original, evita que o intervalo "trave" perto de zero).
    novo_fator = flashcard.fator_facilidade + (0.1 - (5 - qualidade) * (0.08 + (5 - qualidade) * 0.02))
    flashcard.fator_facilidade = max(1.3, novo_fator)

    flashcard.proxima_revisao = hoje_aluno() + timedelta(days=flashcard.intervalo_dias)

    # Guarda o histórico dessa revisão específica — é o que mais pra frente
    # alimenta o calculo do coeficiente de dominio (Seção 6 do schema).
    revisao = RevisaoFlashcard(
        id_flashcard=flashcard.id,
        qualidade=qualidade,
        tempo_resposta_segundos=tempo_resposta,
        # Explícito (e não o default do model) para seguir o relógio único,
        # que os testes conseguem simular.
        revisado_em=datas.agora_utc(),
    )
    db.session.add(revisao)
    db.session.flush()  # grava a revisão na transação para o cálculo já enxergá-la

    atualizar_dominio(id_usuario, flashcard.id_assunto)
    registrar_atividade(id_usuario)  # atualiza a sequência de dias estudados do usuário

    db.session.commit()

    return jsonify({
        "id": flashcard.id,
        "repeticoes": flashcard.repeticoes,
        "intervalo_dias": flashcard.intervalo_dias,
        "fator_facilidade": round(flashcard.fator_facilidade, 2),
        "proxima_revisao": flashcard.proxima_revisao.isoformat(),
    }), 200