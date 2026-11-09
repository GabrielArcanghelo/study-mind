import os
from datetime import timedelta
from dotenv import load_dotenv

load_dotenv()  # carrega o arquivo .env para as variáveis de ambiente do processo

# Valores padrão usados tanto pela Config real (quando a variável falta no .env)
# quanto pela TestConfig.
LIMITE_DIARIO_IA_PADRAO = 30
# Limites por minuto das rotas de IA (flask-limiter). Por aluno: uma rajada de
# um aluno não trava a IA dos outros. Global: a soma de todos fica abaixo da cota
# por minuto do Google (ajuste pelo valor que o Google AI Studio mostra).
LIMITE_IA_POR_MINUTO_ALUNO_PADRAO = "5 per minute"
LIMITE_IA_POR_MINUTO_GLOBAL_PADRAO = "15 per minute"
# O `flutter run -d chrome` sobe em uma porta aleatória, por isso a expressão
# aceita qualquer porta em localhost.
CORS_ORIGENS_PADRAO = r"^http://(localhost|127\.0\.0\.1)(:\d+)?$"
# Maior PDF aceito para sugerir assuntos (Bloco 17).
TAMANHO_MAXIMO_PDF = 10 * 1024 * 1024

# Limites por IP (flask-limiter) nas rotas que um atacante usaria para testar
# senhas ou e-mails em massa. Folgados para o uso normal: vários alunos na mesma
# rede (laboratório, Wi-Fi da faculdade) saem pelo mesmo IP.
LIMITE_LOGIN = "10 per minute"
LIMITE_REGISTRAR = "10 per hour"
LIMITE_ESQUECI_SENHA = "5 per minute"
LIMITE_REDEFINIR_SENHA = "10 per minute"
LIMITE_ALTERAR_SENHA = "5 per minute"
LIMITE_EXCLUIR_CONTA = "5 per minute"
LIMITE_PEDIR_CODIGO_EMAIL = "5 per minute"
LIMITE_CONFIRMAR_EMAIL = "10 per minute"


class ConfigBase:
    """Só constantes. NUNCA leia variáveis de ambiente aqui: a TestConfig herda desta classe."""

    SQLALCHEMY_TRACK_MODIFICATIONS = False  # desliga um recurso do SQLAlchemy que não usaremos e só consome memória

    # Access curto (vai em toda requisição) e refresh longo (só serve para pedir
    # um novo access em /auth/refresh). Assim o aluno não é deslogado no meio do estudo.
    JWT_ACCESS_TOKEN_EXPIRES = timedelta(hours=1)
    JWT_REFRESH_TOKEN_EXPIRES = timedelta(days=30)
    # Rede de segurança: qualquer erro de JWT que não tenha tratador próprio em
    # erros.py também sai com a chave "erro" (o padrão da biblioteca é "msg").
    JWT_ERROR_MESSAGE_KEY = "erro"

    # Teto do corpo de QUALQUER requisição: o PDF de até 10 MB mais uma folga
    # para o envelope do multipart (boundary, cabeçalhos da parte). Acima disso
    # o Flask recusa com 413 antes de ler o corpo (erros.py devolve o JSON).
    # A checagem exata dos 10 MB do arquivo fica em pdf_assuntos_service.
    MAX_CONTENT_LENGTH = TAMANHO_MAXIMO_PDF + 64 * 1024

    # Contagem do limite por IP em memória: basta para um servidor só (o caso do
    # TCC). Com vários servidores, trocar por um Redis compartilhado.
    RATELIMIT_STORAGE_URI = "memory://"


class Config(ConfigBase):
    """Configuração real: tudo que muda por ambiente vem do .env."""

    SQLALCHEMY_DATABASE_URI = os.getenv("DATABASE_URL")
    JWT_SECRET_KEY = os.getenv("JWT_SECRET_KEY")

    GEMINI_API_KEY = os.getenv("GEMINI_API_KEY")
    # Separado em variável própria (em vez de fixo no código) porque nomes de
    # modelo do Gemini mudam com frequência — trocar aqui não exige redeploy de código.
    GEMINI_MODEL = os.getenv("GEMINI_MODEL")

    # Liga/desliga o agendador de notificações (ATIVAR_AGENDADOR=0 no .env desliga).
    ATIVAR_AGENDADOR = os.getenv("ATIVAR_AGENDADOR", "1") == "1"

    # Máximo de usos da IA por aluno por dia: chat, PDF, gerar flashcards e gerar
    # questionário dividem a mesma conta (services/uso_ia_service.py).
    LIMITE_DIARIO_IA = int(os.getenv("LIMITE_DIARIO_IA", str(LIMITE_DIARIO_IA_PADRAO)))
    LIMITE_IA_POR_MINUTO_ALUNO = os.getenv("LIMITE_IA_POR_MINUTO_ALUNO") or LIMITE_IA_POR_MINUTO_ALUNO_PADRAO
    LIMITE_IA_POR_MINUTO_GLOBAL = os.getenv("LIMITE_IA_POR_MINUTO_GLOBAL") or LIMITE_IA_POR_MINUTO_GLOBAL_PADRAO
    # Teto de usos da IA por dia somando TODOS os alunos (controle de custo).
    # Vazio = desligado.
    LIMITE_GLOBAL_DIARIO_IA = int(os.getenv("LIMITE_GLOBAL_DIARIO_IA") or 0) or None

    # Origens liberadas para o Flutter Web (CORS).
    CORS_ORIGENS = os.getenv("CORS_ORIGENS", CORS_ORIGENS_PADRAO)

    # E-mail da recuperação de senha: "simulado" imprime no terminal; "smtp" envia de verdade.
    EMAIL_MODO = os.getenv("EMAIL_MODO", "simulado")
    SMTP_SERVIDOR = os.getenv("SMTP_SERVIDOR", "smtp.gmail.com")
    SMTP_PORTA = int(os.getenv("SMTP_PORTA", "587"))
    SMTP_USUARIO = os.getenv("SMTP_USUARIO")
    SMTP_SENHA = os.getenv("SMTP_SENHA")  # no Gmail, uma "senha de app", não a senha da conta
    EMAIL_REMETENTE = os.getenv("EMAIL_REMETENTE")  # vazio = usa o SMTP_USUARIO

    # Push: "simulado" imprime no terminal; "fcm" envia pelo Firebase.
    PUSH_MODO = os.getenv("PUSH_MODO", "simulado")
    FIREBASE_CREDENCIAIS = os.getenv("FIREBASE_CREDENCIAIS")  # caminho do JSON da conta de serviço

    # O pedido de código roda numa thread, para o tempo de resposta não revelar se a conta existe.
    PROCESSAR_EM_SEGUNDO_PLANO = True


class TestConfig(ConfigBase):
    """
    Configuração dos testes automatizados. Todos os valores são fixos (sem os.getenv),
    então o .env nunca a sobrescreve: nada de MySQL real, chave do Gemini ou agendador.
    Não herda de Config de propósito — uma chave esquecida aqui viria do .env sem aviso.
    """

    TESTING = True
    # Os testes fazem muitos logins seguidos do mesmo "IP". O limite é ligado só
    # nos testes dele (tests/test_limite_requisicoes.py).
    RATELIMIT_ENABLED = False
    SQLALCHEMY_DATABASE_URI = "sqlite:///:memory:"
    JWT_SECRET_KEY = "chave-apenas-para-testes-com-32-bytes!"
    GEMINI_API_KEY = None  # nenhum teste pode chamar o Gemini de verdade
    GEMINI_MODEL = None
    ATIVAR_AGENDADOR = False
    LIMITE_DIARIO_IA = LIMITE_DIARIO_IA_PADRAO
    LIMITE_IA_POR_MINUTO_ALUNO = LIMITE_IA_POR_MINUTO_ALUNO_PADRAO
    LIMITE_IA_POR_MINUTO_GLOBAL = LIMITE_IA_POR_MINUTO_GLOBAL_PADRAO
    LIMITE_GLOBAL_DIARIO_IA = None
    CORS_ORIGENS = CORS_ORIGENS_PADRAO
    EMAIL_MODO = "simulado"
    SMTP_SERVIDOR = "smtp.gmail.com"
    SMTP_PORTA = 587
    SMTP_USUARIO = None
    SMTP_SENHA = None
    EMAIL_REMETENTE = None
    PUSH_MODO = "simulado"  # nenhum teste pode chamar o Firebase de verdade
    FIREBASE_CREDENCIAIS = None
    # Síncrono: o teste confere o resultado logo após a requisição, sem esperar thread.
    PROCESSAR_EM_SEGUNDO_PLANO = False
