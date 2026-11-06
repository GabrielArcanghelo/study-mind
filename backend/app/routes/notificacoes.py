"""
Dispositivos (tokens do Firebase) e histórico de notificações.

POST   /dispositivos          -> registra (ou atualiza) o token FCM deste aparelho
                                 (o campo token_fcm leva o FID, ver push_service.py)
DELETE /dispositivos          -> remove o token (ex.: no logout)
GET    /notificacoes          -> últimas 50 notificações do aluno (com "lida")
POST   /notificacoes/lidas    -> marca como lidas as notificações de `ids`
POST   /notificacoes/teste    -> manda uma notificação de teste para o próprio aluno
                                 (só em desenvolvimento: fora do modo debug, responde 404)
"""

from flask import Blueprint, current_app, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity

from ..extensions import db
from ..models import Dispositivo, Notificacao
from ..services import mensagens_notificacao as msg
from ..services.notificacao_service import criar_e_enviar
from ..utils.datas import agora_utc

dispositivos_bp = Blueprint("dispositivos", __name__, url_prefix="/dispositivos")
notificacoes_bp = Blueprint("notificacoes", __name__, url_prefix="/notificacoes")

PLATAFORMAS_VALIDAS = {"android", "ios", "web"}

# A listagem devolve no máximo 50; o limite folgado só protege o IN (...) do banco.
MAXIMO_IDS_POR_REQUISICAO = 100


def _iso_z(momento):
    return momento.isoformat() + "Z" if momento else None


def _serializar_notificacao(n):
    return {
        "id": n.id,
        "tipo": n.tipo,
        "titulo": n.titulo,
        "corpo": n.corpo,
        "status": n.status.value,
        "id_sessao_estudo": n.id_sessao_estudo,
        "agendado_para": _iso_z(n.agendado_para),
        "enviado_em": _iso_z(n.enviado_em),
        "lida": n.lida_em is not None,
        "lida_em": _iso_z(n.lida_em),
    }


@dispositivos_bp.post("")
@jwt_required()
def registrar_dispositivo():
    id_usuario = int(get_jwt_identity())
    dados = request.get_json(silent=True) or {}

    token = (dados.get("token_fcm") or "").strip()
    plataforma = dados.get("plataforma")

    if not token or len(token) > 255:
        return jsonify({"erro": "O campo token_fcm é obrigatório (até 255 caracteres)."}), 400
    if plataforma is not None and plataforma not in PLATAFORMAS_VALIDAS:
        return jsonify({"erro": "plataforma deve ser android, ios ou web."}), 400

    # O mesmo aparelho pode trocar de conta (logout/login). O token é único:
    # se já existe, passa a pertencer ao usuário atual em vez de duplicar.
    dispositivo = Dispositivo.query.filter_by(token_fcm=token).first()
    criado = dispositivo is None
    if criado:
        dispositivo = Dispositivo(token_fcm=token)
        db.session.add(dispositivo)

    dispositivo.id_usuario = id_usuario
    dispositivo.plataforma = plataforma
    db.session.commit()

    return jsonify({"id": dispositivo.id, "plataforma": dispositivo.plataforma}), 201 if criado else 200


@dispositivos_bp.delete("")
@jwt_required()
def remover_dispositivo():
    id_usuario = int(get_jwt_identity())
    dados = request.get_json(silent=True) or {}
    token = (dados.get("token_fcm") or "").strip()

    dispositivo = Dispositivo.query.filter_by(token_fcm=token, id_usuario=id_usuario).first()
    if not dispositivo:
        return jsonify({"erro": "Dispositivo não encontrado."}), 404

    db.session.delete(dispositivo)
    db.session.commit()
    return "", 204


@notificacoes_bp.get("")
@jwt_required()
def listar_notificacoes():
    id_usuario = int(get_jwt_identity())

    notificacoes = (
        Notificacao.query
        .filter_by(id_usuario=id_usuario)
        .order_by(Notificacao.id.desc())
        .limit(50)
        .all()
    )

    return jsonify([_serializar_notificacao(n) for n in notificacoes]), 200


@notificacoes_bp.post("/lidas")
@jwt_required()
def marcar_como_lidas():
    """
    Corpo: {"ids": [12, 11, ...]}  (obrigatório, lista de inteiros não vazia)

    Só aceita ids explícitos, de propósito: não existe "marcar todas". Assim uma
    notificação que chegou depois de o app carregar a lista nunca é marcada como
    lida sem o aluno tê-la visto. Ids de outros alunos ou inexistentes são
    ignorados (sem revelar se existem). Chamar de novo é inofensivo: quem já
    estava lida mantém o horário original.
    """
    id_usuario = int(get_jwt_identity())
    dados = request.get_json(silent=True) or {}
    ids = dados.get("ids")

    if (
        not isinstance(ids, list)
        or not ids
        or not all(isinstance(i, int) and not isinstance(i, bool) for i in ids)
    ):
        return jsonify({"erro": "O campo ids é obrigatório e deve ser uma lista de inteiros."}), 400
    if len(ids) > MAXIMO_IDS_POR_REQUISICAO:
        return jsonify({"erro": f"Envie no máximo {MAXIMO_IDS_POR_REQUISICAO} ids por vez."}), 400

    marcadas = (
        Notificacao.query
        .filter(
            Notificacao.id_usuario == id_usuario,
            Notificacao.id.in_(ids),
            Notificacao.lida_em.is_(None),
        )
        .update({"lida_em": agora_utc()}, synchronize_session=False)
    )
    db.session.commit()

    return jsonify({"marcadas": marcadas}), 200


@notificacoes_bp.post("/teste")
@jwt_required()
def notificacao_de_teste():
    # O debug só é ligado no app.run() do run.py, depois do create_app: por isso a
    # checagem é feita a cada requisição, e não no registro da rota.
    if not current_app.debug:
        return jsonify({"erro": "Rota disponível só em desenvolvimento."}), 404

    id_usuario = int(get_jwt_identity())

    titulo, corpo = msg.teste()
    notificacao = criar_e_enviar(id_usuario, "teste", titulo, corpo)

    return jsonify({"id": notificacao.id, "status": notificacao.status.value}), 201