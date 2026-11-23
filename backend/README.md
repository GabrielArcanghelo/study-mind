# Study Mind — Back-end

API REST do **Study Mind**, aplicativo de estudos com IA: flashcards com repetição espaçada (SM-2), questionários com correção, anotações, dashboard de domínio por assunto, cronograma de estudos, sequência (streak), notificações e chat com IA.

## Tecnologias

- Python 3.11+ · Flask 3 · Flask-SQLAlchemy · Flask-JWT-Extended
- MySQL 8 (PyMySQL)
- Google Gemini API (geração de conteúdo e chat com *function calling*)
- APScheduler (lembretes e cobranças em segundo plano)
- Firebase Cloud Messaging (push pela API HTTP v1, com modo simulado no terminal)

## Como rodar

1. **Banco de dados:** execute `sql/criar_tabelas.sql` no MySQL Workbench (ele já cria o schema `estudos_ia` e todas as tabelas).
2. **Ambiente virtual e dependências:**
```
   python -m venv venv
   venv\Scripts\activate          # Windows
   python -m pip install -r requirements.txt
```
3. **Arquivo `.env`** na raiz (nunca versione este arquivo; use o `.env.example` como modelo):
```
   DATABASE_URL=mysql+pymysql://USUARIO:SENHA@localhost:3306/estudos_ia
   JWT_SECRET_KEY=<gere com: python -c "import secrets; print(secrets.token_hex(32))">
   GEMINI_API_KEY=<sua chave>
   GEMINI_MODEL=gemini-3.1-flash-lite
   LIMITE_DIARIO_IA=30                         # usos da IA por aluno por dia
   LIMITE_IA_POR_MINUTO_ALUNO=5 per minute     # rajada de um aluno
   LIMITE_IA_POR_MINUTO_GLOBAL=15 per minute   # soma de todos (abaixo da cota do Google)
   LIMITE_GLOBAL_DIARIO_IA=                    # teto diário do servidor; vazio = desligado
   ATIVAR_AGENDADOR=1
   EMAIL_MODO=simulado   # ou smtp (veja o .env.example)
   PUSH_MODO=simulado    # ou fcm (exige FIREBASE_CREDENCIAIS, veja o .env.example)
```
4. **Subir a API:**
```
   flask --app run run --debug
```
   A API fica em `http://127.0.0.1:5000`.

5. **Com Docker Compose (na raiz do repositório):**
```
   docker compose up -d --build
```
   Sobe `db` (MySQL 8 com `sql/criar_tabelas.sql`), `backend` (Gunicorn em `http://localhost:5000`, `GET /saude` para healthcheck) e `frontend` (Nginx em `http://localhost:8080`).

## Convenções

- Autenticação: header `Authorization: Bearer <token>` (obtido em `/auth/login`).
- Erros sempre em JSON: `{"erro": "mensagem"}`.
- Datas em UTC, no formato ISO 8601 com `Z`. O "dia do aluno" usa UTC-3.
- Cada aluno só enxerga seus próprios dados (recurso de outro aluno devolve 404).

## Endpoints

### Autenticação
| Método | Rota | Descrição |
|---|---|---|
| POST | `/auth/registrar` | Cria a conta |
| POST | `/auth/login` | Devolve o token JWT |
| POST | `/auth/refresh` | Novo token de acesso a partir do token de atualização |
| POST | `/auth/esqueci-senha` | `{email}` → envia um código de 6 dígitos (resposta sempre igual; 1 código por minuto) |
| POST | `/auth/redefinir-senha` | `{email, codigo, nova_senha}` → troca a senha (código vale 15 min, uso único, 5 tentativas) e derruba as sessões antigas |

### Perfil
| Método | Rota | Descrição |
|---|---|---|
| GET | `/perfil` | Dados da conta logada |
| PUT | `/perfil` | Altera o nome |
| POST | `/perfil/email/codigo` | `{novo_email, senha_atual}` → confere a senha (403 se errada), verifica disponibilidade (409 se em uso) e envia código de 6 dígitos ao e-mail novo (1 código por minuto) |
| PUT | `/perfil/email` | `{codigo}` → confirma o código (vale 15 min, uso único, 5 tentativas), troca o e-mail mantendo as sessões ativas e avisa o e-mail antigo |
| PUT | `/perfil/senha` | `{senha_atual, nova_senha}` → troca a senha, derruba as outras sessões e devolve par novo de tokens |
| DELETE | `/perfil` | `{senha}` → exclui a conta e todos os dados do aluno (LGPD) |

### Matérias e assuntos
| Método | Rota | Descrição |
|---|---|---|
| POST / GET | `/materias` | Cria / lista matérias |
| GET / PUT / DELETE | `/materias/<id>` | Detalha / edita / remove |
| POST / GET | `/materias/<id>/assuntos` | Cria / lista assuntos |
| PUT / DELETE | `/materias/<id>/assuntos/<id_assunto>` | Edita / remove |
| POST | `/materias/<id>/assuntos/sugerir-pdf` | Multipart, campo `arquivo` (PDF até 10 MB, conferido pelo conteúdo `%PDF-`). A IA sugere até 30 assuntos `{nome, descricao, ja_existe}`; **nada é salvo** e o PDF fica só na memória. Conta 1 uso da cota diária da IA (ver "Cota de uso da IA"). Erros: 400 (sem arquivo, vazio, não é PDF, com senha, ilegível), 413 (> 10 MB), 422 (nenhum assunto), 429 (limite diário), 502 (IA), 503 (limite por minuto ou teto do servidor) |
| POST | `/materias/<id>/assuntos/lote` | `{"assuntos": [{nome, descricao}]}` (1 a 30): cria todos numa transação. Item inválido → 400; nome que já existe na matéria ou repetido no lote (ignora maiúsculas, acentos e espaços) → 409; nesses casos nada é criado |

### Flashcards (SM-2)
| Método | Rota | Descrição |
|---|---|---|
| POST | `/materias/<id>/assuntos/<id_assunto>/flashcards/gerar` | Gera flashcards com IA (corpo: `quantidade` e `dificuldade` — `facil`, `medio` ou `dificil`; padrão `medio`; inválida → 400) |
| GET | `/materias/<id>/assuntos/<id_assunto>/flashcards` | Lista os flashcards do assunto |
| GET | `/flashcards/revisao` | Cartões que vencem hoje |
| POST | `/flashcards/<id>/revisar` | Registra a qualidade da revisão |

### Questionários
| Método | Rota | Descrição |
|---|---|---|
| POST | `/materias/<id>/assuntos/<id_assunto>/questionarios/gerar` | Gera questionário com IA (corpo: `quantidade` e `dificuldade` — `facil`, `medio` ou `dificil`; padrão `medio`; inválida → 400. Opcionais: `banca` — até 100 caracteres, sem ano; Cebraspe, FGV, FCC, Vunesp, Cesgranrio e INEP/ENEM têm formato próprio — e `formato_alternativas` — `quatro`, `cinco` ou `certo_errado`, usado só para outras bancas, padrão `cinco`. Sem banca: genérico com 4 alternativas. A resposta, a listagem e o detalhe trazem `banca`) |
| GET | `/materias/<id>/assuntos/<id_assunto>/questionarios` | Lista os questionários do assunto |
| GET | `/questionarios/<id>` | Detalha um questionário |
| POST | `/questionarios/<id>/responder` | Envia respostas e recebe a correção (cada questão no máximo uma vez; questão repetida ou de outro questionário → 400) |

### Anotações
| Método | Rota | Descrição |
|---|---|---|
| POST / GET | `/materias/<id>/assuntos/<id_assunto>/anotacoes` | Cria / lista |
| GET / PUT / DELETE | `/anotacoes/<id>` | Detalha / edita / remove |

### Dashboard, sequência e desempenho
| Método | Rota | Descrição |
|---|---|---|
| GET | `/dashboard` | Domínio por matéria e assunto + sequência + progresso das metas |
| GET | `/sequencia` | Sequência atual, maior sequência, risco e `regra` (`meta_diaria` quando há meta diária definida, `atividade` quando não há) |
| GET | `/desempenho` | Estatísticas de tempo de resposta e taxa de acerto em questões e flashcards por faixa de tempo (`periodo` = `7d`, `30d` ou `tudo`; filtros opcionais `id_materia` e `id_assunto`) |

### Metas de estudo
| Método | Rota | Descrição |
|---|---|---|
| GET | `/metas` | Metas atuais e progresso de hoje e da semana |
| PUT | `/metas` | Define/edita (`meta_diaria_minutos` 1–720, `meta_semanal_minutos` 1–5040); `null` remove; campo ausente não muda |

Contam os minutos de sessões **concluídas** (no dia do aluno, UTC-3, do
`concluida_em`) mais o tempo de resposta dos flashcards revisados e das questões
respondidas fora de sessão (para não somar em dobro com o cronômetro). A semana
começa na segunda. `percentual` não tem teto (ex.: 120.0) e é `null` quando não
há meta no período. Com meta diária definida, o dia só conta na sequência quando
o tempo estudado chega à meta.

### Sessões de estudo (cronograma)
| Método | Rota | Descrição |
|---|---|---|
| POST / GET | `/sessoes` | Agenda / lista sessões |
| GET / POST | `/sessoes/estudar-agora` | Contexto de estudo imediato (sessão em andamento, última matéria, matérias) / cria e inicia sessão imediata |
| GET | `/sessoes/historico` | Histórico paginado das sessões passadas (filtros: `id_materia`, `status`, `de`, `ate`, `pagina`, `por_pagina`) |
| GET / PUT / DELETE | `/sessoes/<id>` | Detalha / edita / remove |
| POST | `/sessoes/<id>/iniciar` | Inicia (uma por vez) |
| POST | `/sessoes/<id>/concluir` | Conclui e registra atividade |
| POST | `/sessoes/<id>/cancelar` | Cancela |

### Notificações
| Método | Rota | Descrição |
|---|---|---|
| POST / DELETE | `/dispositivos` | Registra / remove o token FCM do aparelho |
| GET | `/notificacoes` | Histórico de notificações (com `lida`, `id_sessao_estudo` e `agendado_para`) |
| POST | `/notificacoes/lidas` | Marca como lidas as notificações de `ids` (obrigatório; não há "todas") |
| POST | `/notificacoes/teste` | Dispara uma notificação de teste |

### Chat com IA
| Método | Rota | Descrição |
|---|---|---|
| POST / GET | `/chat/conversas` | Cria (opcional: `titulo`, `id_assunto`) / lista |
| GET / DELETE | `/chat/conversas/<id>` | Histórico / apaga |
| POST | `/chat/conversas/<id>/mensagens` | Envia `{"conteudo": "..."}` e recebe a resposta |

Na conversa ligada a um assunto, questionários e flashcards gerados pela IA são salvos. Sem assunto, aparecem só no texto.

## Estrutura

```
app/
  __init__.py        # fábrica da aplicação e registro dos blueprints
  config.py          # variáveis de ambiente
  errors.py          # tratamento global de erros
  models.py          # tabelas (SQLAlchemy)
  scheduler.py       # jobs em segundo plano
  routes/            # endpoints
  services/          # regras de negócio (SM-2, domínio, streak, Gemini, chat, notificações)
```

## Cota de uso da IA

A chave do Gemini fica só no servidor e é a mesma para todos os alunos; para o
Google, a cota (requisições por minuto, tokens por minuto e requisições por dia)
é do projeto inteiro. Para um aluno não esgotar a IA dos outros, as **quatro
rotas de IA** (mensagem do chat, PDF → assuntos, gerar flashcards e gerar
questionário) passam pelas mesmas regras (`services/uso_ia_service.py` e
`utils/limite_ia.py`):

| Regra | Configuração | Resposta |
|---|---|---|
| Cota diária por aluno, no dia do aluno (UTC-3). Cada ação conta 1 uso; as quatro rotas somam no mesmo contador (tabela `uso_ia`) | `LIMITE_DIARIO_IA` (padrão 30) | 429 `Você atingiu o limite de N usos da IA por dia. Volte amanhã!` |
| Rajada por aluno (chave = id do JWT, não o IP) | `LIMITE_IA_POR_MINUTO_ALUNO` (padrão `5 per minute`) | 503 |
| Rajada somando todos os alunos | `LIMITE_IA_POR_MINUTO_GLOBAL` (padrão `15 per minute`) | 503 |
| Teto diário do servidor (controle de custo) | `LIMITE_GLOBAL_DIARIO_IA` (vazio = desligado) | 503 |

- O uso é **reservado antes** de chamar o Gemini, com um `UPDATE` condicional e
  atômico: duas requisições simultâneas no último uso não passam as duas.
- Se a IA falhar (502) ou acontecer qualquer erro, o uso é **devolvido**.
- Os tokens de todas as chamadas ao Gemini da ação (inclusive as gerações
  internas do chat) são somados em `uso_ia.tokens_utilizados`, para estimar o custo.
- Pedidos inválidos (400/404) não gastam a cota diária, mas contam na rajada.
- 503, e não 429, nos limites temporários: no app, 429 significa "bloqueado até
  amanhã".

## Limitações conhecidas

- Com `PUSH_MODO=simulado` (padrão), o push só aparece no terminal (`[PUSH SIMULADO]`). Com `PUSH_MODO=fcm`, vai para todos os dispositivos do aluno; registros que o Firebase recusa como inválidos são removidos. Sem dispositivo, a notificação continua `enviada` e visível no app; ela só vira `falhou` se havia dispositivos e todos os envios falharam.
- O arquivo da conta de serviço do Firebase fica fora do Git (`backend/segredos/` já é ignorado, ou uma pasta fora do repositório), e `FIREBASE_CREDENCIAIS` aponta para ele.
- Com `EMAIL_MODO=simulado` (padrão), o código de redefinição de senha aparece no terminal (`[E-MAIL SIMULADO]`).
- Para medir o envio real contra o RNF10: `python -m scripts.medir_envio_email <e-mail de uma conta cadastrada>`. Cada rodada troca o código de redefinição dessa conta. O resultado mais recente está no `PENDENCIAS.md`.
- A chave do Gemini é única e a cota do Google é do projeto inteiro; a divisão justa entre os alunos é feita pela cota de uso da IA (abaixo).