"""
Validação dos campos de texto que chegam no corpo JSON (matérias, assuntos e
anotações).

Sem isso o back-end confia no que o cliente manda: nome vazio, `null` ou texto
maior que a coluna chegam ao MySQL e viram erro 500 genérico. Aqui o problema é
devolvido como 400 com {"erro": "..."}, o mesmo formato do resto da API.

Uso típico numa rota:

    dados, erro = ler_corpo_json(request)
    if erro:
        return jsonify({"erro": erro}), 400
    valores, erro = validar_campos(dados, [Campo("nome", limite=LIMITE_NOME_MATERIA)])
    if erro:
        return jsonify({"erro": erro}), 400
"""

import re
from collections import namedtuple

# Limites em CARACTERES das colunas VARCHAR (ver app/models.py; há um teste que
# garante que estes valores continuam iguais aos das colunas).
LIMITE_NOME_USUARIO = 120
LIMITE_NOME_MATERIA = 100
LIMITE_COR_MATERIA = 7
LIMITE_NOME_ASSUNTO = 150
LIMITE_TITULO_ANOTACAO = 150

# A coluna TEXT do MySQL guarda até 65.535 BYTES (não caracteres): em UTF-8
# uma letra acentuada ocupa 2 bytes ou mais.
LIMITE_BYTES_TEXT = 65535

# Cor no formato #RRGGBB: "#" seguido de exatamente 6 dígitos hexadecimais.
FORMATO_COR = re.compile(r"#[0-9A-Fa-f]{6}")

# nome: chave no JSON (também usada na mensagem de erro)
# obrigatorio: vazio, só espaços ou null são recusados
# limite: máximo de caracteres (VARCHAR)
# limite_bytes: máximo de bytes em UTF-8 (TEXT)
# aparar: remove espaços das pontas antes de validar e de salvar
# formato: expressão regular que o texto inteiro deve respeitar (opcional)
# formato_esperado: como o formato aparece na mensagem de erro (ex.: "#RRGGBB")
Campo = namedtuple(
    "Campo",
    ["nome", "obrigatorio", "limite", "limite_bytes", "aparar", "formato", "formato_esperado"],
    defaults=(True, None, None, True, None, None),
)


def ler_corpo_json(requisicao):
    """
    Devolve (dados, None) ou (None, mensagem de erro).

    Corpo ausente ou JSON inválido vira {}: a validação dos campos cuida do resto.
    Um JSON que não é objeto (lista, número...) é recusado, porque as rotas
    chamam dados.get(...) e quebrariam com 500.
    """
    dados = requisicao.get_json(silent=True)
    if dados is None:
        return {}, None
    if not isinstance(dados, dict):
        return None, "Envie os dados como um objeto JSON."
    return dados, None


def _validar_texto(valor, campo):
    """Devolve (valor pronto para salvar, None) ou (None, mensagem de erro)."""
    if valor is None:
        if campo.obrigatorio:
            return None, f"O campo {campo.nome} é obrigatório."
        return None, None

    if not isinstance(valor, str):
        return None, f"O campo {campo.nome} deve ser um texto."

    texto = valor.strip() if campo.aparar else valor
    if not texto.strip():
        if campo.obrigatorio:
            return None, f"O campo {campo.nome} é obrigatório."
        return None, None  # campo opcional em branco = sem valor

    if campo.limite is not None and len(texto) > campo.limite:
        return None, f"O campo {campo.nome} deve ter no máximo {campo.limite} caracteres."

    if campo.limite_bytes is not None and len(texto.encode("utf-8")) > campo.limite_bytes:
        return None, f"O campo {campo.nome} é longo demais."

    # fullmatch: o texto inteiro precisa casar (nada de "#FFFFFF\n" ou "#FFFFFFxx").
    if campo.formato is not None and not campo.formato.fullmatch(texto):
        return None, f"O campo {campo.nome} deve estar no formato {campo.formato_esperado}."

    return texto, None


def validar_campos(dados, campos, parcial=False):
    """
    Valida os [campos] do dicionário [dados].

    Devolve ({campo: valor pronto para salvar}, None) ou (None, mensagem).
    Com parcial=True (PUT) só valida os campos presentes no JSON: os ausentes
    ficam de fora do resultado e, portanto, não são alterados.
    """
    valores = {}
    for campo in campos:
        if parcial and campo.nome not in dados:
            continue
        valor, erro = _validar_texto(dados.get(campo.nome), campo)
        if erro:
            return None, erro
        valores[campo.nome] = valor
    return valores, None
