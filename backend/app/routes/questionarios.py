"""
Rotas de questionários — todos gerados via IA (Gemini), sem criação manual.

POST /materias/<id_materia>/assuntos/<id_assunto>/questionarios/gerar  -> gera um questionário novo via IA
GET  /materias/<id_materia>/assuntos/<id_assunto>/questionarios        -> lista questionários do assunto
GET  /questionarios/<id_questionario>                                  -> detalhe de um questionário (com questões)
POST /questionarios/<id_questionario>/responder                       -> corrige as respostas do aluno
"""

from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity

from ..extensions import db
from ..models import (
    Materia, Assunto, Questionario, QuestaoQuestionario, OrigemQuestionario,
    TentativaQuestionario, RespostaQuestionario,
)
from ..services.gemini_service import gerar_questionario, ErroGeracaoIA, registrar_falha_ia
from ..services.dominio_service import atualizar_dominio
from ..services.streak_service import registrar_atividade
from ..services.uso_ia_service import uso_da_ia
from ..utils import datas
from ..utils.banca import filtrar_questoes_validas, validar_estilo
from ..utils.dificuldade import validar_dificuldade
from ..utils.limite_ia import limite_ia
from ..utils.tempo_resposta import validar_tempo_resposta

questionarios_bp = Blueprint(
    "questionarios", __name__, url_prefix="/materias/<int:id_materia>/assuntos/<int:id_assunto>/questionarios"
)

# Rota de detalhe não depende de materia/assunto na URL — o próprio
# questionário já sabe a qual assunto pertence.
questionarios_soltos_bp = Blueprint("questionarios_soltos", __name__, url_prefix="/questionarios")


def _buscar_assunto_do_usuario(id_materia, id_assunto, id_usuario):
    return (
        Assunto.query
        .join(Materia, Assunto.materias_id == Materia.id)
        .filter(Assunto.id == id_assunto, Materia.id == id_materia, Materia.usuario_id == id_usuario)
        .first()
    )


def _buscar_questionario_do_usuario(id_questionario, id_usuario):
    return (
        Questionario.query
        .join(Assunto, Questionario.id_assunto == Assunto.id)
        .join(Materia, Assunto.materias_id == Materia.id)
        .filter(Questionario.id == id_questionario, Materia.usuario_id == id_usuario)
        .first()
    )


def _salvar_questionario(questoes_geradas, id_assunto, dificuldade, banca, formato):
    questionario = Questionario(
        id_assunto=id_assunto, origem=OrigemQuestionario.ia, dificuldade=dificuldade, banca=banca,
    )
    db.session.add(questionario)
    db.session.flush()  # garante que questionario.id já existe, sem precisar commitar ainda

    # Validação defensiva, mesmo raciocínio dos flashcards: um item mal
    # formado (ou fora do formato pedido) não derruba a geração inteira, só é ignorado.
    for item in filtrar_questoes_validas(questoes_geradas, formato):
        questao = QuestaoQuestionario(
            id_questionario=questionario.id,
            enunciado=item["enunciado"],
            alternativas=item["alternativas"],
            alternativa_correta=item["alternativa_correta"],
            explicacao=item.get("explicacao"),
        )
        db.session.add(questao)

    db.session.commit()
    return questionario


@questionarios_bp.post("/gerar")
@jwt_required()
@limite_ia
def gerar_questionario_ia(id_materia, id_assunto):
    id_usuario = int(get_jwt_identity())

    assunto = _buscar_assunto_do_usuario(id_materia, id_assunto, id_usuario)
    if not assunto:
        return jsonify({"erro": "Assunto não encontrado."}), 404

    dados = request.get_json(silent=True) or {}
    quantidade = dados.get("quantidade", 10)

    if not isinstance(quantidade, int) or not (1 <= quantidade <= 20):
        return jsonify({"erro": "O campo quantidade deve ser um inteiro entre 1 e 20."}), 400

    dificuldade, erro = validar_dificuldade(dados.get("dificuldade"))
    if erro:
        return jsonify({"erro": erro}), 400

    banca, formato, erro = validar_estilo(dados.get("banca"), dados.get("formato_alternativas"))
    if erro:
        return jsonify({"erro": erro}), 400

    # Conta 1 uso da cota diária do aluno (devolvido se a IA falhar).
    try:
        with uso_da_ia(id_usuario):
            questoes_geradas = gerar_questionario(
                assunto.nome, assunto.descricao, quantidade, dificuldade, banca=banca, formato=formato,
            )
            questionario = _salvar_questionario(questoes_geradas, id_assunto, dificuldade, banca, formato)
    except ErroGeracaoIA as exc:
        return jsonify({"erro": registrar_falha_ia("questionário", exc)}), 502

    return jsonify({
        "id": questionario.id,
        "dificuldade": questionario.dificuldade,
        "banca": questionario.banca,
        "questoes": [
            {
                "id": q.id,
                "enunciado": q.enunciado,
                "alternativas": q.alternativas,
                # alternativa_correta e explicacao não vão aqui de propósito —
                # devolver a resposta certa junto com a pergunta permitiria
                # "colar" no próprio quiz que acabou de ser gerado.
            }
            for q in questionario.questoes
        ],
    }), 201


@questionarios_bp.get("")
@jwt_required()
def listar_questionarios(id_materia, id_assunto):
    id_usuario = int(get_jwt_identity())

    assunto = _buscar_assunto_do_usuario(id_materia, id_assunto, id_usuario)
    if not assunto:
        return jsonify({"erro": "Assunto não encontrado."}), 404

    return jsonify([
        {"id": q.id, "origem": q.origem.value, "criado_em": q.criado_em.isoformat() + "Z", "total_questoes": len(q.questoes),
         "dificuldade": q.dificuldade, "banca": q.banca}
        for q in assunto.questionarios
    ]), 200


@questionarios_soltos_bp.get("/<int:id_questionario>")
@jwt_required()
def obter_questionario(id_questionario):
    id_usuario = int(get_jwt_identity())

    questionario = _buscar_questionario_do_usuario(id_questionario, id_usuario)
    if not questionario:
        return jsonify({"erro": "Questionário não encontrado."}), 404

    return jsonify({
        "id": questionario.id,
        "dificuldade": questionario.dificuldade,
        "banca": questionario.banca,
        "questoes": [
            {"id": q.id, "enunciado": q.enunciado, "alternativas": q.alternativas}
            for q in questionario.questoes
        ],
    }), 200


@questionarios_soltos_bp.post("/<int:id_questionario>/responder")
@jwt_required()
def responder_questionario(id_questionario):
    """
    Corpo esperado:
    {
      "respostas": [
        {"id_questao": 1, "alternativa_selecionada": "Texto da alternativa escolhida",
         "tempo_resposta_segundos": 25},
        ...
      ]
    }
    tempo_resposta_segundos é opcional (0 a 600): tempo em foco na questão até
    a última escolha de alternativa. Sem ele, a resposta fica fora da tela de
    desempenho, mas a correção é a mesma.

    No máximo uma entrada por questão. Questões do questionário que não
    aparecerem aqui são tratadas como não respondidas (contam como erradas).

    Responde 400, sem gravar nada, se algum item não for objeto, se um
    id_questao não pertencer a este questionário, se aparecer repetido ou se
    o tempo for inválido.
    """
    id_usuario = int(get_jwt_identity())

    questionario = _buscar_questionario_do_usuario(id_questionario, id_usuario)
    if not questionario:
        return jsonify({"erro": "Questionário não encontrado."}), 404

    dados = request.get_json(silent=True) or {}
    respostas_enviadas = dados.get("respostas")

    if not isinstance(respostas_enviadas, list) or not respostas_enviadas:
        return jsonify({"erro": "O campo respostas é obrigatório e deve ser uma lista."}), 400

    # Indexa as questões do questionário por id, pra conferência rápida
    # sem precisar de uma query por resposta.
    questoes_por_id = {q.id: q for q in questionario.questoes}

    # Valida tudo ANTES de gravar: uma questão repetida contaria em dobro
    # (pontuação acima de 100) e uma questão de outro questionário não deve
    # ser aceita. Recusar a requisição inteira é mais claro que ignorar em silêncio.
    ids_vistos = set()
    tempos = {}
    for item in respostas_enviadas:
        if not isinstance(item, dict):
            return jsonify({"erro": "Cada item de respostas deve ser um objeto com id_questao e alternativa_selecionada."}), 400
        id_questao = item.get("id_questao")
        # Só int de verdade: em Python, True e 1.0 são iguais a 1 como chave
        # de dicionário e seriam lidos como a questão 1.
        id_valido = isinstance(id_questao, int) and not isinstance(id_questao, bool)
        if not id_valido or id_questao not in questoes_por_id:
            return jsonify({"erro": f"A questão {id_questao} não pertence a este questionário."}), 400
        if id_questao in ids_vistos:
            return jsonify({"erro": f"A questão {id_questao} foi respondida mais de uma vez."}), 400
        ids_vistos.add(id_questao)
        tempos[id_questao], erro = validar_tempo_resposta(item.get("tempo_resposta_segundos"))
        if erro:
            return jsonify({"erro": f"Questão {id_questao}: {erro}"}), 400

    tentativa = TentativaQuestionario(
        id_questionario=questionario.id,
        id_usuario=id_usuario,
        pontuacao=0,  # calculado abaixo, depois de conferir todas as respostas
        concluido_em=datas.agora_utc(),  # relógio único (simulável nos testes)
    )
    db.session.add(tentativa)
    db.session.flush()  # garante tentativa.id antes de criar as respostas vinculadas

    acertos = 0
    detalhes = []

    for item in respostas_enviadas:
        questao = questoes_por_id[item["id_questao"]]  # já validado acima
        alternativa_selecionada = item.get("alternativa_selecionada")

        correta = alternativa_selecionada == questao.alternativa_correta
        if correta:
            acertos += 1

        db.session.add(RespostaQuestionario(
            id_tentativa=tentativa.id,
            id_questao=questao.id,
            alternativa_selecionada=alternativa_selecionada or "",
            correta=correta,
            tempo_resposta_segundos=tempos[questao.id],
        ))

        detalhes.append({
            "id_questao": questao.id,
            "correta": correta,
            "alternativa_correta": questao.alternativa_correta,
            "explicacao": questao.explicacao,
        })

    total_questoes = len(questionario.questoes)
    # Pontuação em percentual, sobre o TOTAL de questões do questionário —
    # não só sobre as que o aluno respondeu. Isso significa que deixar
    # questões em branco também reduz a pontuação, e é proposital.
    tentativa.pontuacao = round((acertos / total_questoes) * 100, 2) if total_questoes else 0

    db.session.flush()  # grava a pontuação na transação pra o cálculo já enxergá-la
    atualizar_dominio(id_usuario, questionario.assunto.id)  
    registrar_atividade(id_usuario)  # atualiza a sequência de dias estudados do usuário

    db.session.commit()

    return jsonify({
        "id_tentativa": tentativa.id,
        "pontuacao": tentativa.pontuacao,
        "acertos": acertos,
        "total_questoes": total_questoes,
        "detalhes": detalhes,
    }), 200