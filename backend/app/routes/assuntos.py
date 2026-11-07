"""
CRUD de assuntos. Diferente de matéria, aqui a posse não é direta —
um assunto pertence a uma matéria, que pertence a um usuário. Por isso,
toda checagem de propriedade passa primeiro pela matéria.

Bloco 17 (PDF → assuntos), em dois passos:
POST /materias/<id>/assuntos/sugerir-pdf -> a IA lê o PDF e SUGERE assuntos (nada é salvo)
POST /materias/<id>/assuntos/lote        -> cria os assuntos que o aluno confirmou (todos ou nenhum)
"""

from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity

from ..extensions import db
from ..models import Materia, Assunto
from ..services.gemini_service import ErroGeracaoIA, registrar_falha_ia, sugerir_assuntos_de_pdf
from ..services.pdf_assuntos_service import (
    ERRO_GRANDE,
    LIMITE_DESCRICAO_SUGERIDA,
    MAXIMO_SUGESTOES,
    marcar_existentes,
    normalizar_nome,
    validar_pdf,
    validar_resposta_ia,
)
from ..services.uso_ia_service import LimiteIAAtingido, limite_diario, mensagem_limite_diario, uso_da_ia, uso_de_hoje
from ..utils.limite_ia import limite_ia
from ..utils.validacao import (
    LIMITE_BYTES_TEXT,
    LIMITE_NOME_ASSUNTO,
    Campo,
    ler_corpo_json,
    validar_campos,
)

assuntos_bp = Blueprint("assuntos", __name__, url_prefix="/materias/<int:materias_id>/assuntos")

CAMPOS_ASSUNTO = [
    Campo("nome", limite=LIMITE_NOME_ASSUNTO),
    Campo("descricao", obrigatorio=False, limite_bytes=LIMITE_BYTES_TEXT),
]


def _buscar_materia_do_usuario(materias_id, usuario_id):
    """Confirma que a matéria existe e pertence ao usuário logado. Reaproveitada em todas as rotas abaixo."""
    return Materia.query.filter_by(id=materias_id, usuario_id=usuario_id).first()


@assuntos_bp.post("")
@jwt_required()
def criar_assunto(materias_id):
    usuario_id = int(get_jwt_identity())

    materia = _buscar_materia_do_usuario(materias_id, usuario_id)
    if not materia:
        return jsonify({"erro": "Matéria não encontrada."}), 404

    dados, erro = ler_corpo_json(request)
    if erro:
        return jsonify({"erro": erro}), 400

    valores, erro = validar_campos(dados, CAMPOS_ASSUNTO)
    if erro:
        return jsonify({"erro": erro}), 400

    assunto = Assunto(
        materias_id=materias_id,
        nome=valores["nome"],
        descricao=valores["descricao"],
    )

    db.session.add(assunto)
    db.session.commit()

    return jsonify({"id": assunto.id, "nome": assunto.nome, "descricao": assunto.descricao}), 201


@assuntos_bp.get("")
@jwt_required()
def listar_assuntos(materias_id):
    usuario_id = int(get_jwt_identity())

    materia = _buscar_materia_do_usuario(materias_id, usuario_id)
    if not materia:
        return jsonify({"erro": "Matéria não encontrada."}), 404

    return jsonify([
        {"id": a.id, "nome": a.nome, "descricao": a.descricao} for a in materia.assuntos
    ]), 200


@assuntos_bp.put("/<int:id_assunto>")
@jwt_required()
def atualizar_assunto(materias_id, id_assunto):
    usuario_id = int(get_jwt_identity())

    materia = _buscar_materia_do_usuario(materias_id, usuario_id)
    if not materia:
        return jsonify({"erro": "Matéria não encontrada."}), 404

    assunto = Assunto.query.filter_by(id=id_assunto, materias_id=materias_id).first()
    if not assunto:
        return jsonify({"erro": "Assunto não encontrado."}), 404

    dados, erro = ler_corpo_json(request)
    if erro:
        return jsonify({"erro": erro}), 400

    # PUT parcial: só valida (e altera) o que veio no JSON.
    valores, erro = validar_campos(dados, CAMPOS_ASSUNTO, parcial=True)
    if erro:
        return jsonify({"erro": erro}), 400

    if "nome" in valores:
        assunto.nome = valores["nome"]
    if "descricao" in valores:
        assunto.descricao = valores["descricao"]

    db.session.commit()

    return jsonify({"id": assunto.id, "nome": assunto.nome, "descricao": assunto.descricao}), 200


@assuntos_bp.delete("/<int:id_assunto>")
@jwt_required()
def deletar_assunto(materias_id, id_assunto):
    usuario_id = int(get_jwt_identity())

    materia = _buscar_materia_do_usuario(materias_id, usuario_id)
    if not materia:
        return jsonify({"erro": "Matéria não encontrada."}), 404

    assunto = Assunto.query.filter_by(id=id_assunto, materias_id=materias_id).first()
    if not assunto:
        return jsonify({"erro": "Assunto não encontrado."}), 404

    db.session.delete(assunto)
    db.session.commit()

    return "", 204


# ---------------------------------------------------------------------------
# PDF → assuntos (Bloco 17)
# ---------------------------------------------------------------------------

@assuntos_bp.post("/sugerir-pdf")
@jwt_required()
@limite_ia
def sugerir_assuntos_pdf(materias_id):
    """
    Recebe um PDF (multipart, campo "arquivo") e devolve os assuntos que a IA
    sugere, marcando os que já existem na matéria. NADA é salvo aqui: o aluno
    revisa a lista no app e confirma pela rota /lote.

    O PDF fica só na memória (ver RequisicaoEmMemoria em app/__init__.py) e
    some ao fim da requisição. Conta 1 uso no limite diário da IA (o mesmo do
    chat), mas só quando a IA respondeu.
    """
    usuario_id = int(get_jwt_identity())

    materia = _buscar_materia_do_usuario(materias_id, usuario_id)
    if not materia:
        return jsonify({"erro": "Matéria não encontrada."}), 404

    # Checagem rápida antes de ler o arquivo: quem já esgotou nem gasta a leitura
    # do PDF. A reserva de verdade (atômica) vem logo antes da IA, em uso_da_ia.
    if uso_de_hoje(usuario_id) >= limite_diario():
        raise LimiteIAAtingido(mensagem_limite_diario(), 429)

    arquivo = request.files.get("arquivo")
    if arquivo is None:
        return jsonify({"erro": "Envie o PDF no campo arquivo."}), 400

    conteudo = arquivo.read()
    erro = validar_pdf(conteudo)
    if erro:
        return jsonify({"erro": erro}), 413 if erro == ERRO_GRANDE else 400

    # Conta 1 uso da cota diária, mesmo que a IA não ache nenhum assunto (ela
    # trabalhou). Resposta inválida ou falha da IA devolvem o uso.
    try:
        with uso_da_ia(usuario_id) as reserva:
            resposta, _tokens = sugerir_assuntos_de_pdf(
                conteudo, materia.nome, MAXIMO_SUGESTOES, LIMITE_NOME_ASSUNTO, LIMITE_DESCRICAO_SUGERIDA,
            )
            sugestoes = validar_resposta_ia(resposta)
    except ErroGeracaoIA as exc:
        return jsonify({"erro": registrar_falha_ia(f"PDF, matéria {materias_id}", exc)}), 502

    if not sugestoes:
        return jsonify({
            "erro": "Não encontramos assuntos de estudo neste PDF. Tente outro arquivo."
        }), 422

    return jsonify({
        "sugestoes": marcar_existentes(sugestoes, [a.nome for a in materia.assuntos]),
        "uso": {"usos_hoje": reserva.usos, "limite_diario": limite_diario()},
    }), 200


@assuntos_bp.post("/lote")
@jwt_required()
def criar_assuntos_em_lote(materias_id):
    """
    Cria de uma vez os assuntos confirmados pelo aluno: {"assuntos": [{"nome", "descricao"}]}.

    Tudo ou nada: TODOS os itens são validados antes de qualquer insert, e o
    commit é um só. Um item inválido ou duplicado recusa o lote inteiro, sem
    criar nenhum assunto. Cada item passa pela mesma validação do POST
    individual (CAMPOS_ASSUNTO).
    """
    usuario_id = int(get_jwt_identity())

    materia = _buscar_materia_do_usuario(materias_id, usuario_id)
    if not materia:
        return jsonify({"erro": "Matéria não encontrada."}), 404

    dados, erro = ler_corpo_json(request)
    if erro:
        return jsonify({"erro": erro}), 400

    itens = dados.get("assuntos")
    if not isinstance(itens, list) or not itens:
        return jsonify({"erro": "Envie a lista assuntos com pelo menos um item."}), 400
    if len(itens) > MAXIMO_SUGESTOES:
        return jsonify({"erro": f"Envie no máximo {MAXIMO_SUGESTOES} assuntos por vez."}), 400

    existentes = {normalizar_nome(a.nome) for a in materia.assuntos}
    vistos = set()
    novos = []
    for posicao, item in enumerate(itens, start=1):
        if not isinstance(item, dict):
            return jsonify({"erro": f"Assunto {posicao}: envie um objeto com nome e descricao."}), 400

        valores, erro = validar_campos(item, CAMPOS_ASSUNTO)
        if erro:
            return jsonify({"erro": f"Assunto {posicao}: {erro}"}), 400

        nome = valores["nome"]
        chave = normalizar_nome(nome)
        if chave in existentes:
            return jsonify({"erro": f"Já existe um assunto chamado \"{nome}\" nesta matéria."}), 409
        if chave in vistos:
            return jsonify({"erro": f"O assunto \"{nome}\" aparece mais de uma vez na lista."}), 409
        vistos.add(chave)

        novos.append(Assunto(materias_id=materias_id, nome=nome, descricao=valores["descricao"]))

    # Um único commit: se o banco falhar no meio, o tratador global de erros
    # (erros.py) faz o rollback e nenhum assunto fica gravado.
    db.session.add_all(novos)
    db.session.commit()

    return jsonify([
        {"id": a.id, "nome": a.nome, "descricao": a.descricao} for a in novos
    ]), 201
