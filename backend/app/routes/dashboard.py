"""
Dashboard de métricas de estudo.

GET /dashboard  -> coeficiente de domínio por matéria e por assunto, sequência e
                   progresso das metas, do usuário logado

O coeficiente gravado em dominio_assunto é o valor "no dia em que o aluno
estudou". Aqui, na leitura, aplicamos o decaimento por tempo sem estudar,
então o dashboard sempre mostra o valor de hoje.
"""

from flask import Blueprint, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity

from ..models import Materia, DominioAssunto
from ..services.dominio_service import aplicar_decaimento
from ..services.metas_service import obter_progresso_metas
from ..services.streak_service import obter_sequencia
dashboard_bp = Blueprint("dashboard", __name__, url_prefix="/dashboard")


@dashboard_bp.get("")
@jwt_required()
def obter_dashboard():
    id_usuario = int(get_jwt_identity())

    materias = Materia.query.filter_by(usuario_id=id_usuario).all()

    # Uma única query para todos os coeficientes do aluno, indexados por assunto.
    dominios = {
        d.id_assunto: d
        for d in DominioAssunto.query.filter_by(id_usuario=id_usuario).all()
    }

    resultado = []

    for materia in materias:
        assuntos_json = []
        coeficientes = []

        for assunto in materia.assuntos:
            dominio = dominios.get(assunto.id)

            if dominio is None:
                # Assunto ainda não estudado: aparece na lista, mas sem
                # coeficiente e fora da média da matéria.
                assuntos_json.append({
                    "id": assunto.id,
                    "nome": assunto.nome,
                    "coeficiente": None,
                    "estudado": False,
                })
                continue

            coeficiente_atual = round(
                aplicar_decaimento(dominio.coeficiente_dominio, dominio.ultima_vez_estudado), 2
            )
            coeficientes.append(coeficiente_atual)

            assuntos_json.append({
                "id": assunto.id,
                "nome": assunto.nome,
                "coeficiente": coeficiente_atual,
                "estudado": True,
                "total_interacoes": dominio.total_interacoes,
                "interacoes_corretas": dominio.interacoes_corretas,
                "ultima_vez_estudado": dominio.ultima_vez_estudado.isoformat() + "Z" if dominio.ultima_vez_estudado else None,
            })

        resultado.append({
            "id": materia.id,
            "nome": materia.nome,
            "cor": materia.cor,
            "coeficiente_medio": round(sum(coeficientes) / len(coeficientes), 2) if coeficientes else None,
            "assuntos_estudados": len(coeficientes),
            "total_assuntos": len(materia.assuntos),
            "assuntos": assuntos_json,
        })

    return jsonify({
        "sequencia": obter_sequencia(id_usuario),
        # Metas no mesmo GET: o Início carrega com uma requisição só (RNF05).
        "metas": obter_progresso_metas(id_usuario),
        "materias": resultado,
    }), 200