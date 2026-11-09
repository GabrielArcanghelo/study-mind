"""
Rotas da agenda de estudos (sessões planejadas manualmente pelo aluno).

POST   /sessoes                  -> cria uma sessão planejada
GET    /sessoes                  -> lista sessões (filtros opcionais: de, ate, status)
GET    /sessoes/historico        -> sessões passadas, filtradas e paginadas (US07)
GET    /sessoes/<id>             -> detalhe de uma sessão
PUT   /sessoes/<id>             -> edita (somente enquanto estiver pendente)
DELETE /sessoes/<id>             -> remove (não permitido se estiver em andamento)
POST   /sessoes/<id>/cancelar    -> pendente ou em_andamento -> cancelada
POST   /sessoes/<id>/iniciar     -> pendente (ainda no horário) -> em_andamento (devolve os dados do timer)
POST   /sessoes/<id>/concluir    -> em_andamento -> concluida
GET    /sessoes/estudar-agora    -> assunto sugerido + sessão em andamento (botão do Início)
POST   /sessoes/estudar-agora    -> cria e já inicia uma sessão imediata (US06)

Convenção de datas: tudo é guardado em UTC (sem fuso no banco). Quem envia
datas com fuso (ex.: 2026-10-10T08:00:00-03:00) é convertido para UTC; datas
sem fuso são tratadas como UTC. O app converte para o horário local ao exibir.
"""

from datetime import datetime, timedelta, timezone

from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity
from sqlalchemy import and_, case, or_

from ..extensions import db
from ..models import Materia, Assunto, SessaoEstudo, StatusSessao, TipoSessao
from ..services.streak_service import verificar_dia, verificar_meta_de_hoje
from ..utils import datas

sessoes_bp = Blueprint("sessoes", __name__, url_prefix="/sessoes")

# Teto da sessão imediata: quem esquece o cronômetro ligado não registra mais que isso.
TETO_SESSAO_IMEDIATA = timedelta(hours=4)

# Paginação do histórico (US07): o app pede de 20 em 20.
HISTORICO_LIMITE_PADRAO = 20
HISTORICO_LIMITE_MAXIMO = 50
STATUS_DO_HISTORICO = ("concluida", "cancelada", "perdida")


# ---------------------------------------------------------------------------
# Auxiliares
# ---------------------------------------------------------------------------

def _para_utc_naive(texto):
    """Converte uma string ISO 8601 em datetime UTC sem fuso. Levanta ValueError se inválida."""
    if not isinstance(texto, str):
        raise ValueError("data inválida")
    # fromisoformat não aceita o sufixo 'Z' em versões antigas do Python
    dt = datetime.fromisoformat(texto.replace("Z", "+00:00"))
    if dt.tzinfo is not None:
        dt = dt.astimezone(timezone.utc).replace(tzinfo=None)
    return dt


def _iso(dt):
    return dt.isoformat() + "Z" if dt else None


def _serializar(sessao):
    duracao = int((sessao.fim_previsto - sessao.inicio_previsto).total_seconds())
    return {
        "id": sessao.id,
        "titulo": sessao.titulo,
        "id_assunto": sessao.id_assunto,
        "tipo_sessao": sessao.tipo_sessao.value,
        "imediata": sessao.imediata,
        "inicio_previsto": _iso(sessao.inicio_previsto),
        "fim_previsto": _iso(sessao.fim_previsto),
        "duracao_segundos": duracao,
        "status": sessao.status.value,
        "iniciada_em": _iso(sessao.iniciada_em),
        "concluida_em": _iso(sessao.concluida_em),
    }


def _buscar_sessao_do_usuario(id_sessao, id_usuario):
    return SessaoEstudo.query.filter_by(id=id_sessao, id_usuario=id_usuario).first()


def _buscar_assunto_do_usuario(id_assunto, id_usuario):
    return (
        Assunto.query
        .join(Materia, Assunto.materias_id == Materia.id)
        .filter(Assunto.id == id_assunto, Materia.usuario_id == id_usuario)
        .first()
    )


def _assunto_pertence_ao_usuario(id_assunto, id_usuario):
    return _buscar_assunto_do_usuario(id_assunto, id_usuario) is not None


def _sessao_em_andamento(id_usuario):
    """Uma sessão em andamento por vez (agendada ou imediata): o timer do app é único."""
    return SessaoEstudo.query.filter_by(
        id_usuario=id_usuario, status=StatusSessao.em_andamento
    ).first()


def _erro_ja_em_andamento(sessao):
    return jsonify({
        "erro": "Já existe uma sessão em andamento.",
        "id_sessao_em_andamento": sessao.id,
    }), 409


def _existe_conflito(id_usuario, inicio, fim, ignorar_id=None):
    """Há outra sessão ativa (pendente/em andamento) que se sobrepõe a [inicio, fim)?"""
    consulta = SessaoEstudo.query.filter(
        SessaoEstudo.id_usuario == id_usuario,
        # A imediata não ocupa a agenda: o fim_previsto dela é só o teto de 4 h,
        # e sem isso ela impediria agendar qualquer coisa nas próximas 4 h.
        SessaoEstudo.imediata.is_(False),
        SessaoEstudo.status.in_([StatusSessao.pendente, StatusSessao.em_andamento]),
        SessaoEstudo.inicio_previsto < fim,
        SessaoEstudo.fim_previsto > inicio,
    )
    if ignorar_id is not None:
        consulta = consulta.filter(SessaoEstudo.id != ignorar_id)
    return consulta.first() is not None


def _perdida_efetiva(agora):
    """
    Perdida gravada pelo job OU pendente agendada já vencida que o job ainda não
    marcou (ele roda a cada minuto e pode estar desligado).
    """
    return or_(
        SessaoEstudo.status == StatusSessao.perdida,
        and_(
            SessaoEstudo.status == StatusSessao.pendente,
            SessaoEstudo.imediata.is_(False),
            SessaoEstudo.fim_previsto <= agora,
        ),
    )


def _data_de_referencia():
    """
    Data que posiciona a sessão no histórico: o dia em que o tempo foi
    CONTABILIZADO (concluida_em, a mesma regra das metas) ou, sem conclusão,
    o horário em que estava marcada. Uma sessão 23h30–00h30 aparece no dia da conclusão.
    """
    return case(
        (SessaoEstudo.status == StatusSessao.concluida, SessaoEstudo.concluida_em),
        else_=SessaoEstudo.inicio_previsto,
    )


def _no_periodo(de, ate):
    """
    Mesmo critério de _data_de_referencia, escrito por ramo para o MySQL usar
    os índices (concluídas: id_usuario+status+concluida_em; demais: id_usuario+status+inicio_previsto).
    """
    concluidas = [SessaoEstudo.status == StatusSessao.concluida]
    demais = [SessaoEstudo.status != StatusSessao.concluida]
    if de is not None:
        concluidas.append(SessaoEstudo.concluida_em >= de)
        demais.append(SessaoEstudo.inicio_previsto >= de)
    if ate is not None:
        concluidas.append(SessaoEstudo.concluida_em < ate)
        demais.append(SessaoEstudo.inicio_previsto < ate)
    return or_(and_(*concluidas), and_(*demais))


def _inteiro_da_query(nome, padrao, minimo, maximo=None):
    """Lê um inteiro opcional da query string. Levanta ValueError se inválido."""
    bruto = request.args.get(nome)
    if bruto in (None, ""):
        return padrao
    valor = int(bruto)
    if valor < minimo or (maximo is not None and valor > maximo):
        raise ValueError(nome)
    return valor


def _validar_dados(dados, id_usuario, parcial=False):
    """
    Valida e normaliza o corpo de criação/edição.
    Retorna (campos, erro). Em edição (parcial=True) só valida o que veio.
    """
    campos = {}

    if "titulo" in dados or not parcial:
        titulo = (dados.get("titulo") or "").strip()
        if not titulo or len(titulo) > 150:
            return None, "O campo titulo é obrigatório (até 150 caracteres)."
        campos["titulo"] = titulo

    if "id_assunto" in dados:
        id_assunto = dados["id_assunto"]
        if id_assunto is not None:
            if not isinstance(id_assunto, int) or not _assunto_pertence_ao_usuario(id_assunto, id_usuario):
                return None, "Assunto não encontrado."
        campos["id_assunto"] = id_assunto

    if "tipo_sessao" in dados:
        try:
            campos["tipo_sessao"] = TipoSessao[dados["tipo_sessao"]]
        except (KeyError, TypeError):
            validos = ", ".join(t.name for t in TipoSessao)
            return None, f"tipo_sessao inválido. Use um destes: {validos}."

    for nome in ("inicio_previsto", "fim_previsto"):
        if nome in dados or not parcial:
            try:
                campos[nome] = _para_utc_naive(dados.get(nome))
            except (ValueError, TypeError):
                return None, f"O campo {nome} é obrigatório, em formato ISO 8601 (ex.: 2026-10-10T08:00:00-03:00)."

    return campos, None


# ---------------------------------------------------------------------------
# CRUD
# ---------------------------------------------------------------------------

@sessoes_bp.post("")
@jwt_required()
def criar_sessao():
    id_usuario = int(get_jwt_identity())
    dados = request.get_json(silent=True) or {}

    campos, erro = _validar_dados(dados, id_usuario)
    if erro:
        return jsonify({"erro": erro}), 400

    if campos["fim_previsto"] <= campos["inicio_previsto"]:
        return jsonify({"erro": "fim_previsto deve ser depois de inicio_previsto."}), 400

    if campos["inicio_previsto"] < datas.agora_utc():
        return jsonify({"erro": "Não é possível agendar uma sessão no passado."}), 400

    if _existe_conflito(id_usuario, campos["inicio_previsto"], campos["fim_previsto"]):
        return jsonify({"erro": "Já existe uma sessão neste horário."}), 409

    sessao = SessaoEstudo(id_usuario=id_usuario, **campos)
    db.session.add(sessao)
    db.session.commit()

    return jsonify(_serializar(sessao)), 201


@sessoes_bp.get("")
@jwt_required()
def listar_sessoes():
    id_usuario = int(get_jwt_identity())

    consulta = SessaoEstudo.query.filter_by(id_usuario=id_usuario)

    # Filtro por intervalo: ?de=...&ate=... (ISO 8601). Útil para "a semana" no app.
    try:
        if request.args.get("de"):
            consulta = consulta.filter(SessaoEstudo.inicio_previsto >= _para_utc_naive(request.args["de"]))
        if request.args.get("ate"):
            consulta = consulta.filter(SessaoEstudo.inicio_previsto < _para_utc_naive(request.args["ate"]))
    except ValueError:
        return jsonify({"erro": "Os filtros de e ate devem estar em formato ISO 8601."}), 400

    if request.args.get("status"):
        try:
            consulta = consulta.filter(SessaoEstudo.status == StatusSessao[request.args["status"]])
        except KeyError:
            return jsonify({"erro": "status inválido."}), 400

    sessoes = consulta.order_by(SessaoEstudo.inicio_previsto).all()
    return jsonify([_serializar(s) for s in sessoes]), 200


@sessoes_bp.get("/historico")
@jwt_required()
def historico_sessoes():
    """
    Sessões PASSADAS (concluídas, canceladas e perdidas, agendadas e imediatas),
    mais recentes primeiro. Pendentes futuras e em andamento ficam na Agenda.

    Query (todas opcionais): id_materia, status (concluida|cancelada|perdida),
    de (inclusive), ate (exclusivo), limite (1–50, padrão 20), offset (>= 0).
    Resposta: {itens, total, tempo_total_segundos, limite, offset}. O total e o
    tempo cobrem TODO o filtro, não só a página (resumo do topo da tela).
    """
    id_usuario = int(get_jwt_identity())
    agora = datas.agora_utc()
    perdida = _perdida_efetiva(agora)

    try:
        limite = _inteiro_da_query("limite", HISTORICO_LIMITE_PADRAO, 1, HISTORICO_LIMITE_MAXIMO)
        offset = _inteiro_da_query("offset", 0, 0)
        id_materia = _inteiro_da_query("id_materia", None, 1)
    except ValueError:
        return jsonify({"erro": "limite (1 a 50), offset (0 ou mais) e id_materia devem ser inteiros válidos."}), 400

    try:
        de = _para_utc_naive(request.args["de"]) if request.args.get("de") else None
        ate = _para_utc_naive(request.args["ate"]) if request.args.get("ate") else None
    except ValueError:
        return jsonify({"erro": "Os filtros de e ate devem estar em formato ISO 8601."}), 400
    if de is not None and ate is not None and de >= ate:
        return jsonify({"erro": "O filtro de deve ser anterior a ate."}), 400

    status = request.args.get("status")
    if status:
        if status not in STATUS_DO_HISTORICO:
            return jsonify({"erro": "status inválido. Use concluida, cancelada ou perdida."}), 400
        criterio_status = perdida if status == "perdida" else SessaoEstudo.status == StatusSessao[status]
    else:
        criterio_status = or_(
            SessaoEstudo.status.in_([StatusSessao.concluida, StatusSessao.cancelada]),
            perdida,
        )

    filtros = [SessaoEstudo.id_usuario == id_usuario, criterio_status, _no_periodo(de, ate)]

    def consulta(*colunas):
        base = db.session.query(*colunas) if colunas else SessaoEstudo.query
        if id_materia is not None:
            # A matéria vem pelo assunto; sessão sem assunto fica fora deste filtro.
            base = base.join(Assunto, SessaoEstudo.id_assunto == Assunto.id).filter(
                Assunto.materias_id == id_materia
            )
        return base.filter(*filtros)

    total = consulta(db.func.count(SessaoEstudo.id)).scalar()

    # Mesma conta de metas_service: concluida_em - iniciada_em das concluídas.
    pares = consulta(SessaoEstudo.iniciada_em, SessaoEstudo.concluida_em).filter(
        SessaoEstudo.status == StatusSessao.concluida
    ).all()
    tempo_total = sum(int((fim - inicio).total_seconds()) for inicio, fim in pares)

    sessoes = (
        consulta()
        .order_by(_data_de_referencia().desc(), SessaoEstudo.id.desc())
        .limit(limite)
        .offset(offset)
        .all()
    )

    return jsonify({
        "itens": [_serializar(s) for s in sessoes],
        "total": total,
        "tempo_total_segundos": tempo_total,
        "limite": limite,
        "offset": offset,
    }), 200


@sessoes_bp.get("/<int:id_sessao>")
@jwt_required()
def obter_sessao(id_sessao):
    id_usuario = int(get_jwt_identity())

    sessao = _buscar_sessao_do_usuario(id_sessao, id_usuario)
    if not sessao:
        return jsonify({"erro": "Sessão não encontrada."}), 404

    return jsonify(_serializar(sessao)), 200


@sessoes_bp.put("/<int:id_sessao>")
@jwt_required()
def editar_sessao(id_sessao):
    id_usuario = int(get_jwt_identity())

    sessao = _buscar_sessao_do_usuario(id_sessao, id_usuario)
    if not sessao:
        return jsonify({"erro": "Sessão não encontrada."}), 404

    if sessao.status != StatusSessao.pendente:
        return jsonify({"erro": "Só é possível editar sessões pendentes."}), 409

    dados = request.get_json(silent=True) or {}
    campos, erro = _validar_dados(dados, id_usuario, parcial=True)
    if erro:
        return jsonify({"erro": erro}), 400

    novo_inicio = campos.get("inicio_previsto", sessao.inicio_previsto)
    novo_fim = campos.get("fim_previsto", sessao.fim_previsto)

    if novo_fim <= novo_inicio:
        return jsonify({"erro": "fim_previsto deve ser depois de inicio_previsto."}), 400

    if _existe_conflito(id_usuario, novo_inicio, novo_fim, ignorar_id=sessao.id):
        return jsonify({"erro": "Já existe uma sessão neste horário."}), 409

    for nome, valor in campos.items():
        setattr(sessao, nome, valor)

    db.session.commit()
    return jsonify(_serializar(sessao)), 200


@sessoes_bp.delete("/<int:id_sessao>")
@jwt_required()
def excluir_sessao(id_sessao):
    id_usuario = int(get_jwt_identity())

    sessao = _buscar_sessao_do_usuario(id_sessao, id_usuario)
    if not sessao:
        return jsonify({"erro": "Sessão não encontrada."}), 404

    if sessao.status == StatusSessao.em_andamento:
        return jsonify({"erro": "Conclua ou cancele a sessão antes de excluí-la."}), 409

    db.session.delete(sessao)
    db.session.commit()
    return "", 204


# ---------------------------------------------------------------------------
# Ciclo de vida: cancelar -> iniciar -> concluir
# ---------------------------------------------------------------------------

@sessoes_bp.post("/<int:id_sessao>/cancelar")
@jwt_required()
def cancelar_sessao(id_sessao):
    id_usuario = int(get_jwt_identity())

    sessao = _buscar_sessao_do_usuario(id_sessao, id_usuario)
    if not sessao:
        return jsonify({"erro": "Sessão não encontrada."}), 404

    if sessao.status not in (StatusSessao.pendente, StatusSessao.em_andamento):
        return jsonify({"erro": "Só é possível cancelar sessões pendentes ou em andamento."}), 409

    # Cancelada não conta tempo estudado nem sequência: concluida_em fica vazio.
    sessao.status = StatusSessao.cancelada
    # Flashcards e questões feitos durante ela deixam de estar "dentro de uma
    # sessão" e voltam a somar na meta, que pode ter sido batida agora.
    verificar_meta_de_hoje(id_usuario)
    db.session.commit()
    return jsonify(_serializar(sessao)), 200


@sessoes_bp.post("/<int:id_sessao>/iniciar")
@jwt_required()
def iniciar_sessao(id_sessao):
    id_usuario = int(get_jwt_identity())

    sessao = _buscar_sessao_do_usuario(id_sessao, id_usuario)
    if not sessao:
        return jsonify({"erro": "Sessão não encontrada."}), 404

    if sessao.status != StatusSessao.pendente:
        return jsonify({"erro": "Só é possível iniciar sessões pendentes."}), 409

    # O job marca como "perdida" a cada minuto; até lá (ou com o agendador
    # desligado) a sessão vencida ainda estaria "pendente".
    if sessao.fim_previsto <= datas.agora_utc():
        return jsonify({"erro": "O horário desta sessão já terminou. Agende uma nova."}), 409

    ja_em_andamento = _sessao_em_andamento(id_usuario)
    if ja_em_andamento:
        return _erro_ja_em_andamento(ja_em_andamento)

    sessao.status = StatusSessao.em_andamento
    sessao.iniciada_em = datas.agora_utc()
    db.session.commit()

    # A DURAÇÃO do timer é a duração planejada (fim_previsto - inicio_previsto),
    # independente de quando o aluno de fato apertou "iniciar". O app conta a
    # partir de iniciada_em, então se for fechado e reaberto, recalcula o restante.
    resposta = _serializar(sessao)
    resposta["segundos_restantes"] = resposta["duracao_segundos"]
    return jsonify(resposta), 200


@sessoes_bp.post("/<int:id_sessao>/concluir")
@jwt_required()
def concluir_sessao(id_sessao):
    id_usuario = int(get_jwt_identity())

    sessao = _buscar_sessao_do_usuario(id_sessao, id_usuario)
    if not sessao:
        return jsonify({"erro": "Sessão não encontrada."}), 404

    if sessao.status != StatusSessao.em_andamento:
        return jsonify({"erro": "Só é possível concluir sessões em andamento."}), 409

    sessao.status = StatusSessao.concluida
    # Quem esquece o app aberto não "estuda" além do planejado. O limite é
    # iniciada_em + duração (o timer conta a duração completa a partir do início real).
    # Na sessão imediata, fim_previsto − inicio_previsto é o TETO_SESSAO_IMEDIATA,
    # então esta mesma linha limita o tempo registrado a 4 h.
    fim_do_timer = sessao.iniciada_em + (sessao.fim_previsto - sessao.inicio_previsto)
    sessao.concluida_em = min(datas.agora_utc(), fim_do_timer)
    # A sequência conta no dia do aluno em que a sessão terminou de fato (já
    # limitado acima), não no dia do clique: 23h–23h59 concluída à 00h10 é do dia anterior.
    verificar_dia(id_usuario, dia=datas.para_horario_aluno(sessao.concluida_em).date())
    db.session.commit()

    resposta = _serializar(sessao)
    resposta["tempo_estudado_segundos"] = int((sessao.concluida_em - sessao.iniciada_em).total_seconds())
    return jsonify(resposta), 200


# ---------------------------------------------------------------------------
# Estudar agora (US06, RNF02, RN03)
# ---------------------------------------------------------------------------

@sessoes_bp.get("/estudar-agora")
@jwt_required()
def contexto_estudar_agora():
    """
    Tudo o que o botão do Início precisa numa chamada só: o assunto para
    pré-selecionar (o da última sessão iniciada, agendada ou imediata) e a
    sessão em andamento, se houver. Fica no servidor porque o aluno usa mais
    de um aparelho.
    """
    id_usuario = int(get_jwt_identity())

    ultima = (
        SessaoEstudo.query
        .filter(
            SessaoEstudo.id_usuario == id_usuario,
            SessaoEstudo.iniciada_em.isnot(None),
            SessaoEstudo.id_assunto.isnot(None),  # assunto excluído vira NULL (SET NULL)
        )
        .order_by(SessaoEstudo.iniciada_em.desc(), SessaoEstudo.id.desc())
        .first()
    )
    em_andamento = _sessao_em_andamento(id_usuario)

    return jsonify({
        "id_assunto_sugerido": ultima.id_assunto if ultima else None,
        "sessao_em_andamento": _serializar(em_andamento) if em_andamento else None,
    }), 200


@sessoes_bp.post("/estudar-agora")
@jwt_required()
def estudar_agora():
    """
    Cria a sessão já em andamento. Ela nunca fica "pendente", então os jobs de
    lembrete, atraso e perdida não a enxergam. A conclusão é sempre do aluno (RN01).
    """
    id_usuario = int(get_jwt_identity())
    dados = request.get_json(silent=True) or {}

    # RN03: todo tempo de estudo fica ligado a um assunto (e, por ele, a uma matéria).
    id_assunto = dados.get("id_assunto")
    # bool é subclasse de int em Python: sem esse teste, true viraria o assunto 1.
    if isinstance(id_assunto, bool) or not isinstance(id_assunto, int):
        return jsonify({"erro": "Escolha um assunto para estudar."}), 400

    assunto = _buscar_assunto_do_usuario(id_assunto, id_usuario)
    if not assunto:
        return jsonify({"erro": "Assunto não encontrado."}), 400

    ja_em_andamento = _sessao_em_andamento(id_usuario)
    if ja_em_andamento:
        return _erro_ja_em_andamento(ja_em_andamento)

    agora = datas.agora_utc()
    sessao = SessaoEstudo(
        id_usuario=id_usuario,
        id_assunto=assunto.id,
        titulo=f"{assunto.materia.nome}: {assunto.nome}"[:150],
        tipo_sessao=TipoSessao.livre,
        imediata=True,
        inicio_previsto=agora,
        fim_previsto=agora + TETO_SESSAO_IMEDIATA,
        status=StatusSessao.em_andamento,
        iniciada_em=agora,
    )
    db.session.add(sessao)
    db.session.commit()

    return jsonify(_serializar(sessao)), 201