"""
Regras do Bloco 17 (PDF → assuntos), separadas da rota para serem testáveis
sem HTTP nem Gemini:

  validar_pdf          -> o arquivo é mesmo um PDF legível, sem senha e até 10 MB?
  validar_resposta_ia  -> a resposta da IA segue o formato fixo combinado?
  normalizar_nome      -> chave de comparação para achar assuntos duplicados
  marcar_existentes    -> marca as sugestões cujo nome já existe na matéria

O PDF só existe em memória (bytes): nada aqui grava em disco ou no banco.
"""

import unicodedata
from io import BytesIO

from pypdf import PdfReader
from pypdf.errors import PyPdfError

from ..config import TAMANHO_MAXIMO_PDF
from ..utils.validacao import LIMITE_NOME_ASSUNTO
from .gemini_service import ErroGeracaoIA

MAXIMO_SUGESTOES = 30
# A coluna descricao é TEXT, mas a sugestão pede uma descrição CURTA: uma frase.
LIMITE_DESCRICAO_SUGERIDA = 300

# Todo PDF começa com estes bytes ("assinatura" ou "número mágico").
ASSINATURA_PDF = b"%PDF-"

ERRO_VAZIO = "O arquivo está vazio."
ERRO_GRANDE = "O arquivo deve ter no máximo 10 MB."
ERRO_NAO_PDF = "O arquivo enviado não é um PDF."
ERRO_SENHA = "O PDF está protegido por senha. Remova a senha e envie de novo."
ERRO_ILEGIVEL = "Não foi possível ler o PDF. O arquivo pode estar corrompido."


def validar_pdf(conteudo: bytes):
    """
    Confere o CONTEÚDO do arquivo, não a extensão nem o tipo informado pelo
    navegador (os dois são escolhidos por quem envia e podem mentir).

    Devolve None se o PDF serve, ou a mensagem de erro para o aluno.
    """
    if not conteudo:
        return ERRO_VAZIO
    if len(conteudo) > TAMANHO_MAXIMO_PDF:
        return ERRO_GRANDE
    if not conteudo.startswith(ASSINATURA_PDF):
        return ERRO_NAO_PDF

    try:
        leitor = PdfReader(BytesIO(conteudo))
        if leitor.is_encrypted:
            # Muitos PDFs têm só "senha de proprietário" (bloqueia imprimir ou
            # copiar) e abrem com senha vazia: esses são aceitos. Só recusa o
            # que realmente pede senha para abrir.
            if not leitor.decrypt(""):
                return ERRO_SENHA
        if len(leitor.pages) == 0:
            return ERRO_ILEGIVEL
    except (PyPdfError, ValueError, KeyError, TypeError, OSError):
        # O pypdf levanta tipos variados para arquivos quebrados; todos viram
        # a mesma mensagem amigável.
        return ERRO_ILEGIVEL
    return None


def normalizar_nome(nome: str) -> str:
    """
    "  Frações " e "fracoes" viram a mesma chave: ignora maiúsculas, acentos,
    espaços nas pontas e espaços repetidos no meio.
    """
    sem_acento = "".join(
        c for c in unicodedata.normalize("NFKD", nome) if not unicodedata.combining(c)
    )
    return " ".join(sem_acento.casefold().split())


def _texto_curto(valor, limite):
    """Texto aparado dentro do limite; None se vazio; False se inválido."""
    if not isinstance(valor, str):
        return False
    texto = " ".join(valor.split())
    if not texto:
        return None
    if len(texto) > limite:
        return False
    return texto


def validar_resposta_ia(dados) -> list[dict]:
    """
    A resposta precisa ser {"assuntos": [{"nome": str, "descricao": str}]}.

    - Estrutura fora do contrato (não é objeto, sem lista, mais de 30 itens)
      é tratada como falha da IA: ErroGeracaoIA, que a rota transforma em 502.
    - Itens isolados ruins (sem nome, nome ou descrição longos demais, tipos
      errados) são descartados, e os bons seguem.
    - Nomes repetidos dentro da própria resposta ficam só na 1ª ocorrência.

    Devolve a lista limpa [{"nome", "descricao"}] (pode ser vazia).
    """
    if not isinstance(dados, dict) or not isinstance(dados.get("assuntos"), list):
        raise ErroGeracaoIA("Resposta da IA fora do formato {\"assuntos\": [...]}.")

    itens = dados["assuntos"]
    if len(itens) > MAXIMO_SUGESTOES:
        raise ErroGeracaoIA(f"A IA devolveu {len(itens)} assuntos (máximo {MAXIMO_SUGESTOES}).")

    sugestoes, vistos = [], set()
    for item in itens:
        if not isinstance(item, dict):
            continue
        nome = _texto_curto(item.get("nome"), LIMITE_NOME_ASSUNTO)
        if not nome:
            continue
        descricao = item.get("descricao")
        descricao = None if descricao is None else _texto_curto(descricao, LIMITE_DESCRICAO_SUGERIDA)
        if descricao is False:
            continue

        chave = normalizar_nome(nome)
        if chave in vistos:
            continue
        vistos.add(chave)
        sugestoes.append({"nome": nome, "descricao": descricao})
    return sugestoes


def marcar_existentes(sugestoes: list[dict], nomes_existentes) -> list[dict]:
    """Acrescenta "ja_existe" a cada sugestão, comparando pelos nomes normalizados."""
    existentes = {normalizar_nome(n) for n in nomes_existentes}
    return [{**s, "ja_existe": normalizar_nome(s["nome"]) in existentes} for s in sugestoes]
