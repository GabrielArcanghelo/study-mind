"""
Chat livre com a IA: histórico e funções disponíveis (function calling).
O limite diário de uso fica em uso_ia_service (a rota reserva o uso antes de chamar responder).

PAPEL DE CADA PEÇA
  gemini_service.conversar  -> fala com o Gemini e cuida do "vai-e-volta" das funções
  chat_service (este arquivo) -> sabe O QUE a IA pode fazer (as funções) e COMO fazer
                                 (consultas ao banco, geração de questionário)
  routes/chat.py            -> recebe as requisições HTTP

FUNÇÕES QUE A IA PODE CHAMAR
  gerar_questionario     -> cria questões sobre qualquer tema (salva se a conversa tem assunto)
  gerar_flashcards       -> cria flashcards (salva no assunto escolhido, entrando na revisão SM-2)
  listar_assuntos        -> lista os assuntos do aluno, para a IA escolher onde salvar
  consultar_desempenho   -> lê o coeficiente de domínio e a sequência REAIS do aluno
  consultar_agenda       -> lê as próximas sessões de estudo do aluno
  consultar_metas        -> lê as metas e o progresso REAL de hoje e da semana (US10, RN05)

A IA nunca acessa o banco diretamente: ela só PEDE a função, e quem executa é
o nosso código, sempre filtrando pelos dados do aluno logado.
A IA só SUGERE ajustes no cronograma: nenhuma função cria ou altera sessões.
"""

from datetime import timedelta

from ..extensions import db
from ..models import (
    Materia, Assunto, DominioAssunto, Flashcard, Questionario, QuestaoQuestionario, OrigemQuestionario,
    SessaoEstudo, StatusSessao, ConversaIA, MensagemIA, PapelMensagem, IntencaoMensagem,
)
from .dominio_service import aplicar_decaimento
from .gemini_service import conversar, gerar_flashcards, gerar_questionario
from .metas_service import detalhar_progresso, obter_progresso_metas
from .streak_service import obter_sequencia
from ..utils import datas
from ..utils.datas import agora_aluno, hoje_aluno, para_horario_aluno
from ..utils.banca import filtrar_questoes_validas, validar_estilo
from ..utils.dificuldade import validar_dificuldade

MAX_MENSAGENS_HISTORICO = 20   # só as últimas N mensagens vão para a IA (controla custo e tamanho)
QUANTIDADE_PADRAO_QUESTOES = 10
DIAS_DA_SEMANA = ["segunda", "terça", "quarta", "quinta", "sexta", "sábado", "domingo"]


# ---------------------------------------------------------------------------
# Funções que a IA pode pedir
# ---------------------------------------------------------------------------

DECLARACOES_FUNCOES = [
    {
        "name": "gerar_questionario",
        "description": (
            "Gera um questionário (múltipla escolha ou Certo/Errado) sobre qualquer tema pedido pelo aluno. "
            "Use sempre que o aluno pedir questões, perguntas de prova, exercícios, simulado ou quiz."
        ),
        "parameters": {
            "type": "object",
            "properties": {
                "tema": {"type": "string", "description": "O assunto das questões, como o aluno pediu."},
                "quantidade": {"type": "integer", "description": "Número de questões, de 1 a 20. Padrão: 10."},
                "dificuldade": {
                    "type": "string",
                    "enum": ["facil", "medio", "dificil"],
                    "description": (
                        "Nível de dificuldade, só se o aluno pedir: facil (lembrar e compreender), "
                        "medio (aplicar) ou dificil (analisar e avaliar). Omita para usar medio."
                    ),
                },
                "banca": {
                    "type": "string",
                    "description": (
                        "Só se o aluno pedir questões no estilo de uma banca de concurso ou vestibular "
                        "(ex.: Cebraspe, FGV, FCC, Vunesp, Cesgranrio, ENEM). Passe só o nome da banca, "
                        "sem ano nem edição. Omita para questões genéricas."
                    ),
                },
                "formato_alternativas": {
                    "type": "string",
                    "enum": ["quatro", "cinco", "certo_errado"],
                    "description": (
                        "Só para banca que não seja Cebraspe, FGV, FCC, Vunesp, Cesgranrio ou INEP/ENEM "
                        "(essas já têm formato próprio): quatro (A a D), cinco (A a E) ou certo_errado. "
                        "Omita se o aluno não disser; o padrão para outras bancas é cinco."
                    ),
                },
            },
            "required": ["tema"],
        },
    },
    {
        "name": "listar_assuntos",
        "description": (
            "Lista os assuntos (e suas matérias) que o aluno cadastrou, com o id de cada um. "
            "Use antes de gerar_flashcards quando precisar descobrir em qual assunto salvar os cartões."
        ),
    },
    {
        "name": "gerar_flashcards",
        "description": (
            "Gera flashcards (pergunta e resposta) sobre um tema e, se houver um assunto, SALVA os cartões nele "
            "para entrarem na fila de revisão com repetição espaçada. Use sempre que o aluno pedir flashcards, "
            "cartões de estudo ou cartas de revisão."
        ),
        "parameters": {
            "type": "object",
            "properties": {
                "tema": {"type": "string", "description": "O tema dos flashcards, como o aluno pediu."},
                "quantidade": {"type": "integer", "description": "Número de flashcards, de 1 a 30. Padrão: 10."},
                "dificuldade": {
                    "type": "string",
                    "enum": ["facil", "medio", "dificil"],
                    "description": (
                        "Nível de dificuldade, só se o aluno pedir: facil (lembrar e compreender), "
                        "medio (aplicar) ou dificil (analisar e avaliar). Omita para usar medio."
                    ),
                },
                "id_assunto": {
                    "type": "integer",
                    "description": "Id do assunto do aluno onde salvar (obtido em listar_assuntos). Opcional se a conversa já tem um assunto.",
                },
            },
            "required": ["tema"],
        },
    },
    {
        "name": "consultar_desempenho",
        "description": (
            "Consulta o desempenho REAL do aluno: coeficiente de domínio (0 a 100) de cada assunto "
            "estudado e a sequência de dias estudando. Na sequência, regra='meta_diaria' significa que um dia "
            "só conta quando o aluno bate a meta diária de minutos (sessões, flashcards e questões somam tempo); "
            "regra='atividade' (aluno sem meta diária) significa que qualquer estudo no dia conta. Use para sugerir "
            "o que revisar, montar dicas personalizadas de rotina ou avaliar o progresso."
        ),
    },
    {
        "name": "consultar_agenda",
        "description": (
            "Consulta as próximas sessões de estudo agendadas pelo aluno. Use para sugerir ajustes "
            "de rotina, ver se há tempo livre ou lembrar o que está marcado."
        ),
        "parameters": {
            "type": "object",
            "properties": {
                "dias": {"type": "integer", "description": "Quantos dias à frente consultar, de 1 a 14. Padrão: 7."},
            },
        },
    },
    {
        "name": "consultar_metas",
        "description": (
            "Consulta as metas de estudo do aluno (diária e semanal, em minutos; sessões concluídas, flashcards e "
            "questões somam tempo) e o progresso REAL de hoje "
            "e da semana, com quanto falta e o ritmo diário necessário para fechar a semana. Use para sugerir "
            "ajustes no cronograma, avaliar se ele está no ritmo ou responder sobre as metas."
        ),
    },
]


def _fn_gerar_questionario(args, ctx):
    tema = str(args.get("tema") or "").strip()[:200]
    if not tema:
        return {"erro": "O tema é obrigatório."}

    try:
        quantidade = int(args.get("quantidade") or QUANTIDADE_PADRAO_QUESTOES)
    except (TypeError, ValueError):
        quantidade = QUANTIDADE_PADRAO_QUESTOES
    quantidade = max(1, min(20, quantidade))
    dificuldade, erro = validar_dificuldade(args.get("dificuldade"))
    if erro:
        return {"erro": erro}
    # Mesma validação da rota: se a IA mandar "FGV 2019", recebe o erro e
    # corrige na rodada seguinte do function calling.
    banca, formato, erro = validar_estilo(args.get("banca"), args.get("formato_alternativas"))
    if erro:
        return {"erro": erro}

    itens = gerar_questionario(tema, None, quantidade, dificuldade, banca=banca, formato=formato)
    validos = filtrar_questoes_validas(itens, formato)
    if not validos:
        return {"erro": "Não foi possível montar questões válidas para esse tema."}

    # Se a conversa está ligada a um assunto do aluno, o questionário é SALVO e
    # pode ser respondido e corrigido pelas rotas normais (/questionarios/<id>).
    # Sem assunto, ele só aparece no texto da conversa.
    id_questionario = None
    id_assunto = ctx["conversa"].id_assunto
    if id_assunto:
        questionario = Questionario(
            id_assunto=id_assunto, origem=OrigemQuestionario.ia, dificuldade=dificuldade, banca=banca,
        )
        db.session.add(questionario)
        db.session.flush()
        for item in validos:
            db.session.add(QuestaoQuestionario(
                id_questionario=questionario.id,
                enunciado=item["enunciado"],
                alternativas=item["alternativas"],
                alternativa_correta=item["alternativa_correta"],
                explicacao=item.get("explicacao"),
            ))
        id_questionario = questionario.id
        ctx["id_questionario"] = id_questionario

    return {
        "tema": tema,
        "dificuldade": dificuldade,
        "banca": banca,
        "salvo": id_questionario is not None,
        "id_questionario": id_questionario,
        "questoes": validos,
    }


def _assunto_do_usuario(id_assunto, id_usuario):
    return (
        Assunto.query
        .join(Materia, Assunto.materias_id == Materia.id)
        .filter(Assunto.id == id_assunto, Materia.usuario_id == id_usuario)
        .first()
    )


def _fn_listar_assuntos(args, ctx):
    linhas = (
        db.session.query(Assunto, Materia)
        .join(Materia, Assunto.materias_id == Materia.id)
        .filter(Materia.usuario_id == ctx["id_usuario"])
        .order_by(Materia.nome, Assunto.nome)
        .limit(50)
        .all()
    )
    resultado = {
        "assuntos": [{"id_assunto": a.id, "assunto": a.nome, "materia": m.nome} for a, m in linhas],
        "assunto_da_conversa": ctx["conversa"].id_assunto,
    }
    if not linhas:
        resultado["observacao"] = "O aluno ainda não cadastrou nenhum assunto."
    return resultado


def _fn_gerar_flashcards(args, ctx):
    tema = str(args.get("tema") or "").strip()[:200]
    if not tema:
        return {"erro": "O tema é obrigatório."}

    try:
        quantidade = int(args.get("quantidade") or QUANTIDADE_PADRAO_QUESTOES)
    except (TypeError, ValueError):
        quantidade = QUANTIDADE_PADRAO_QUESTOES
    quantidade = max(1, min(30, quantidade))
    dificuldade, erro = validar_dificuldade(args.get("dificuldade"))
    if erro:
        return {"erro": erro}

    # Onde salvar: o assunto que a IA indicou (conferido contra os dados do
    # aluno, nunca confiamos cegamente no id) ou, se não indicou, o da conversa.
    id_assunto = None
    id_pedido = args.get("id_assunto")
    if id_pedido is not None:
        try:
            id_pedido = int(id_pedido)
        except (TypeError, ValueError):
            id_pedido = None
        if id_pedido is None or not _assunto_do_usuario(id_pedido, ctx["id_usuario"]):
            return {"erro": "Assunto inválido. Use listar_assuntos para ver os ids disponíveis."}
        id_assunto = id_pedido
    elif ctx["conversa"].id_assunto:
        id_assunto = ctx["conversa"].id_assunto

    itens = gerar_flashcards(tema, None, quantidade, dificuldade)
    validos = [i for i in itens if isinstance(i, dict) and i.get("pergunta") and i.get("resposta")]
    if not validos:
        return {"erro": "Não foi possível montar flashcards válidos para esse tema."}

    if id_assunto:
        for item in validos:
            db.session.add(Flashcard(
                id_assunto=id_assunto,
                pergunta=item["pergunta"],
                resposta=item["resposta"],
                proxima_revisao=hoje_aluno(),
                dificuldade=dificuldade,
            ))
        ctx["flashcards_criados"] += len(validos)

    resultado = {
        "tema": tema,
        "dificuldade": dificuldade,
        "salvo": id_assunto is not None,
        "id_assunto": id_assunto,
        "total": len(validos),
        "flashcards": [{"pergunta": i["pergunta"], "resposta": i["resposta"]} for i in validos],
    }
    if id_assunto is None:
        resultado["observacao"] = (
            "Os flashcards NÃO foram salvos porque não há assunto definido. Mostre-os ao aluno e ofereça "
            "salvá-los: se ele escolher um assunto, chame listar_assuntos e depois gerar_flashcards com o id_assunto."
        )
    return resultado


def _fn_consultar_desempenho(args, ctx):
    linhas = (
        db.session.query(DominioAssunto, Assunto, Materia)
        .join(Assunto, DominioAssunto.id_assunto == Assunto.id)
        .join(Materia, Assunto.materias_id == Materia.id)
        .filter(DominioAssunto.id_usuario == ctx["id_usuario"])
        .all()
    )

    assuntos = []
    for dominio, assunto, materia in linhas:
        coeficiente = aplicar_decaimento(dominio.coeficiente_dominio, dominio.ultima_vez_estudado)
        assuntos.append({
            "materia": materia.nome,
            "assunto": assunto.nome,
            "coeficiente_atual": round(coeficiente, 1),
            "ultima_vez_estudado": (
                para_horario_aluno(dominio.ultima_vez_estudado).date().isoformat()
                if dominio.ultima_vez_estudado else None
            ),
        })
    assuntos.sort(key=lambda a: a["coeficiente_atual"])  # os mais fracos primeiro

    resultado = {"assuntos": assuntos, "sequencia": obter_sequencia(ctx["id_usuario"])}
    if not assuntos:
        resultado["observacao"] = "O aluno ainda não estudou nenhum assunto (sem flashcards revisados nem quizzes feitos)."
    return resultado


def _fn_consultar_agenda(args, ctx):
    try:
        dias = int(args.get("dias") or 7)
    except (TypeError, ValueError):
        dias = 7
    dias = max(1, min(14, dias))

    agora = datas.agora_utc()
    sessoes = (
        SessaoEstudo.query
        .filter(
            SessaoEstudo.id_usuario == ctx["id_usuario"],
            SessaoEstudo.status == StatusSessao.pendente,
            SessaoEstudo.inicio_previsto >= agora,
            SessaoEstudo.inicio_previsto < agora + timedelta(days=dias),
        )
        .order_by(SessaoEstudo.inicio_previsto)
        .all()
    )

    def _local(dt):
        return para_horario_aluno(dt).strftime("%d/%m %H:%M")  # horário do aluno, não UTC

    resultado = {
        "sessoes": [
            {
                "titulo": s.titulo,
                "inicio": _local(s.inicio_previsto),
                "fim": _local(s.fim_previsto),
                "duracao_minutos": int((s.fim_previsto - s.inicio_previsto).total_seconds() // 60),
            }
            for s in sessoes
        ],
    }
    if not sessoes:
        resultado["observacao"] = f"Nenhuma sessão agendada nos próximos {dias} dias."
    return resultado


def _fn_consultar_metas(args, ctx):
    hoje = hoje_aluno()
    resultado = detalhar_progresso(obter_progresso_metas(ctx["id_usuario"], hoje), hoje)
    resultado["hoje"] = f"{DIAS_DA_SEMANA[hoje.weekday()]}, {hoje.strftime('%d/%m')}"
    if resultado["diaria"]["meta_minutos"] is None and resultado["semanal"]["meta_minutos"] is None:
        resultado["observacao"] = "O aluno não definiu metas; sugira definir no card de metas da tela Início."
    return resultado


_FUNCOES = {
    "gerar_questionario": _fn_gerar_questionario,
    "listar_assuntos": _fn_listar_assuntos,
    "gerar_flashcards": _fn_gerar_flashcards,
    "consultar_desempenho": _fn_consultar_desempenho,
    "consultar_agenda": _fn_consultar_agenda,
    "consultar_metas": _fn_consultar_metas,
}


def _executar_funcao(nome, argumentos, ctx):
    funcao = _FUNCOES.get(nome)
    if funcao is None:
        return {"erro": f"Função desconhecida: {nome}"}
    return funcao(argumentos, ctx)


# ---------------------------------------------------------------------------
# Instrução do sistema
# ---------------------------------------------------------------------------

def _instrucao_sistema():
    agora_local = agora_aluno()
    return f"""Você é o assistente de estudos do Study Mind, um app de estudos para estudantes brasileiros.
Hoje é {agora_local.strftime("%d/%m/%Y")}, {agora_local.strftime("%H:%M")} (horário de Brasília).

Responda sempre em português do Brasil, de forma clara, didática e objetiva.
Você ajuda o aluno a: tirar dúvidas e entender conteúdos, fazer resumos, montar questões de prova,
sugerir rotinas e técnicas de estudo e acompanhar o progresso.

REGRAS
- Quando o aluno pedir questões, perguntas de prova, simulado ou quiz, SEMPRE use a função gerar_questionario.
- Quando o aluno pedir flashcards ou cartões de estudo, SEMPRE use a função gerar_flashcards. Se a conversa não tiver
  assunto e o aluno indicar um dos assuntos dele, use listar_assuntos para achar o id e salve nesse assunto.
- Se o aluno pedir um nível de dificuldade (ex.: "5 questões difíceis"), passe o parâmetro dificuldade: facil para
  fácil/simples/básico, medio para médio/intermediário e dificil para difícil/desafiador/avançado. Sem pedido,
  omita o parâmetro (o padrão é medio).
- Se o aluno pedir questões no estilo de uma banca (ex.: "questões estilo Cebraspe", "simulado da FGV"), passe
  o parâmetro banca só com o nome dela, sem ano nem edição. Sem pedido, omita banca. Nunca diga que as questões
  caíram numa prova real: elas são inéditas, apenas no estilo da banca.
- Questões Certo/Errado: mostre a afirmação e as opções Certo e Errado, sem letras.
- Você NÃO consegue criar matérias nem assuntos. Se o aluno quiser salvar os flashcards e ainda não tiver um assunto
  adequado, peça que ele crie o assunto no app e depois peça de novo, ou use listar_assuntos para sugerir um dos
  assuntos que ele já tem.
- Se gerar_flashcards devolver salvo=true: confirme quantos foram salvos, mostre as perguntas (e respostas) e diga
  que eles já entraram na fila de revisão.
- Se gerar_flashcards devolver salvo=false: mostre os cartões (pergunta e resposta) e, no final, acrescente uma
  frase curta avisando que eles NÃO foram salvos e oferecendo salvá-los: se o aluno já tiver um assunto adequado
  (consulte listar_assuntos), sugira esse assunto pelo nome; se não tiver, peça que ele crie o assunto no app e
  depois peça de novo. Assim os cartões entram na fila de revisão.
- Para dicas de rotina, sugestões do que revisar ou análise de progresso, consulte ANTES os dados reais com
  consultar_desempenho, consultar_agenda e/ou consultar_metas. Nunca invente notas, datas, metas ou sequências.
- Para sugerir ajustes no cronograma, consulte ANTES consultar_metas, consultar_desempenho e consultar_agenda e
  cruze os três: quanto falta das metas, os assuntos com menor domínio e os horários já ocupados. Proponha sessões
  concretas (dia, horário, assunto e duração) que não conflitem com a agenda.
- Você NÃO cria, altera nem cancela sessões de estudo. Nunca diga que agendou algo: apresente a sugestão e oriente
  o aluno a agendar ele mesmo na aba Agenda.
- Sugira apenas matérias e assuntos que o aluno cadastrou. Se ele não tiver metas, sugira defini-las no card de
  metas da tela Início.
- Se gerar_questionario devolver salvo=true: liste apenas os enunciados e as alternativas (sem gabarito) e avise
  que o questionário foi salvo com aquele id, para ser respondido e corrigido na tela de questionários.
- Se gerar_questionario devolver salvo=false: liste as questões numeradas e coloque o gabarito, com a explicação
  de cada uma, no final. Depois do gabarito, acrescente uma frase curta avisando que o questionário NÃO foi
  salvo e oferecendo salvá-lo: se o aluno já tiver um assunto adequado (consulte listar_assuntos), sugira
  esse assunto pelo nome; se não tiver, peça que ele crie o assunto no app e depois peça de novo. Assim
  ele poderá responder e ser corrigido na tela de questionários.
- Resumos e explicações você escreve diretamente, sem usar funções.
- Se o assunto fugir muito de estudos, responda brevemente e traga a conversa de volta aos estudos.
- Use formatação simples: listas e títulos curtos."""


# ---------------------------------------------------------------------------
# Orquestração de uma mensagem
# ---------------------------------------------------------------------------

def _montar_historico(conversa):
    ultimas = (
        MensagemIA.query
        .filter_by(id_conversa=conversa.id)
        .order_by(MensagemIA.id.desc())
        .limit(MAX_MENSAGENS_HISTORICO)
        .all()
    )
    ultimas.reverse()  # volta para a ordem cronológica

    return [
        {"role": "user" if m.papel == PapelMensagem.usuario else "model", "parts": [{"text": m.conteudo}]}
        for m in ultimas
    ]


def _definir_intencao(funcoes_chamadas):
    if "gerar_questionario" in funcoes_chamadas:
        return IntencaoMensagem.gerar_questionario
    if "gerar_flashcards" in funcoes_chamadas:
        return IntencaoMensagem.gerar_flashcards
    if any(f in ("consultar_desempenho", "consultar_agenda", "consultar_metas") for f in funcoes_chamadas):
        return IntencaoMensagem.dica_estudo
    return IntencaoMensagem.conversa


def responder(conversa, texto_usuario, id_usuario):
    """
    Processa uma mensagem do aluno e devolve (mensagem_do_assistente, id_questionario_gerado, flashcards_criados).

    As duas mensagens (aluno e assistente) só são gravadas DEPOIS que a IA
    respondeu com sucesso. Assim, se a IA falhar, não sobra no histórico uma
    pergunta sem resposta — o que também mantém a alternância usuário/modelo
    que a API exige.

    Quem chama faz o commit (e o rollback em caso de ErroGeracaoIA).
    """
    contexto = {"id_usuario": id_usuario, "conversa": conversa, "id_questionario": None, "flashcards_criados": 0}

    historico = _montar_historico(conversa)
    historico.append({"role": "user", "parts": [{"text": texto_usuario}]})

    texto, funcoes_chamadas, tokens = conversar(
        historico,
        _instrucao_sistema(),
        DECLARACOES_FUNCOES,
        lambda nome, args: _executar_funcao(nome, args, contexto),
    )

    intencao = _definir_intencao(funcoes_chamadas)

    db.session.add(MensagemIA(
        id_conversa=conversa.id, papel=PapelMensagem.usuario, conteudo=texto_usuario, intencao=intencao,
    ))
    resposta = MensagemIA(
        id_conversa=conversa.id,
        papel=PapelMensagem.assistente,
        conteudo=texto,
        intencao=intencao,
        id_questionario_gerado=contexto["id_questionario"],
        tokens_utilizados=tokens,
    )
    db.session.add(resposta)

    # O título da conversa vem da primeira pergunta do aluno.
    if not conversa.titulo:
        conversa.titulo = texto_usuario.strip().replace("\n", " ")[:60]
    conversa.atualizado_em = datas.agora_utc()

    db.session.flush()

    return resposta, contexto["id_questionario"], contexto["flashcards_criados"]