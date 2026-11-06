# DESIGN.md — Sistema visual v2 do Study Mind

Este documento é a **fonte da verdade do visual** do front-end. O desenvolvedor deve segui-lo à risca ao criar ou alterar qualquer tela.

## 0. Como usar esta pasta

| Arquivo | Para que serve |
|---|---|
| `design/DESIGN.md` | Regras, tokens (cores, fontes, espaçamentos) e mapa tela → arquivo Dart. **Leia inteiro antes de mexer na UI.** |
| `design/telas/NN-Nome.png` | Imagem de referência de cada tela (celular 390×844 em 2x; web 1440×900). **Abra a imagem da tela antes de implementá-la.** |
| `design/fonte-html/Nome.dc.html` | Código HTML do mockup. Use para tirar **valores exatos** (cores, tamanhos, raios, espaçamentos) que estão nos `style="..."`. Não é para converter HTML em Flutter; é só referência numérica. |
| `design/ROTEIRO.md` | Pedidos prontos, na ordem, para implementar o redesign em blocos. |

**Regras de interpretação:**
1. **Visual vem do design; comportamento vem do código atual.** Textos de erro, validações, rotas, providers e regras de negócio já existentes continuam valendo. O redesign troca a aparência, não a lógica.
2. **Os dados nas imagens são exemplos** (nomes de matérias, horários, percentuais). Use sempre os dados reais da API.
3. **Itens marcados com 🆕 exigem lógica nova** (ou mudança de API). Não implemente esses itens por conta própria: liste-os e pergunte ao autor antes.
4. Se o design e as regras do projeto conflitarem, **as regras do projeto vencem** (por exemplo, não adicionar pacotes sem perguntar).
5. Funcionar em **claro e escuro**, no **celular e no navegador** (≥ 600 px usa menu lateral).

---

## 1. Princípios

- **Foco calmo, progresso visível.** Fundo levemente azulado, poucas cores fortes, cada cor com uma função fixa.
- **Uma cor = um significado.** Nunca use uma cor de função (verde, laranja, violeta, coral) só para "enfeitar".
- **Cor nunca sozinha:** todo estado colorido tem também texto ou ícone (acessibilidade).
- **Contraste mínimo 4,5:1** para texto. Toques com área mínima de **48 px**.

## 2. Cores

### 2.1 Cores de função (tema claro)

| Token | Hex | Uso | Psicologia |
|---|---|---|---|
| `primaria` (Azul Foco) | `#3346D3` | Marca, botões principais, aba ativa, timer, links | Azul acalma e favorece a concentração |
| `primariaEscura` | `#2536A8` | Pressionado/hover, texto azul sobre branco em botões invertidos | |
| `primariaSuave` | `#EEF0FD` | Fundo de item selecionado, chips ativos, avisos informativos | |
| `primariaTextoSuave` | `#24317F` | Texto sobre `primariaSuave` | |
| `sucesso` (Verde Domínio) | `#0E9F6E` | Barras/anéis de progresso, meta cumprida, domínio alto | Crescimento e conquista |
| `sucessoTexto` | `#047857` | Texto verde sobre branco | |
| `sucessoForte` | `#046C4E` | Botão "Fácil", texto sobre `sucessoSuave` | |
| `sucessoSuave` | `#E7F7F0` | Fundos de "Concluída", "Dominado", trilho do anel de meta | |
| `chama` (Laranja Chama) | `#F2711C` | Sequência (streak), "Atrasada", lembretes, domínio médio | Energia e urgência leve |
| `chamaTexto` | `#9A4309` | Texto sobre `chamaSuave` | |
| `chamaSuave` | `#FFF1E6` | Cartão da sequência, etiqueta "Atrasada", "Difícil" | |
| `ia` (Violeta IA) | `#7A5AF8` | **Tudo que é gerado pela IA**: botões "Gerar…", chat, selo "Gerada por IA" | Criatividade e inteligência |
| `iaTexto` | `#5B3FD6` | Texto violeta | |
| `iaSuave` | `#F2EEFF` | Fundo de selos/explicações da IA | |
| `erro` (Coral Alerta) | `#DC3D43` | Erros reais, "Não lembrei", "Perdida", domínio baixo | Uso raro para manter o peso |
| `erroTexto` | `#B42318` | Texto coral | |
| `erroSuave` | `#FDECEC` | Fundo de erro | |
| `erroBotao` | `#C62F35` | Botão destrutivo ("Excluir conta") | |

> Branco sobre `sucesso` (#0E9F6E) tem contraste 3,4:1: só use com texto ≥ 18 px em negrito. Para botões verdes use `sucessoForte`.

### 2.2 Neutros

| Token | Hex | Uso |
|---|---|---|
| `tinta` | `#121826` | Texto principal |
| `texto2` | `#3A4254` | Texto de corpo secundário |
| `textoSuave` | `#586174` | Legendas, datas, rótulos (6,2:1 no branco) |
| `bordaCampo` | `#CBD1E1` | Borda de campos e botões secundários |
| `borda` | `#E4E7EF` | Borda de cartões |
| `trilho` | `#EEF0F5` | Fundo de barras de progresso, chips neutros |
| `abasFundo` | `#E9EBF2` | Fundo do seletor de abas segmentado |
| `fundo` | `#F5F6FA` | Fundo das telas (`scaffoldBackgroundColor`) |
| `superficie` | `#FFFFFF` | Cartões, folhas, diálogos |
| `veu` | `#5A5F6E` (ou preto 55%) | Fundo atrás de diálogos e folhas |

### 2.3 Tema escuro / modo foco

Usado no tema escuro geral e **sempre** nas telas de sessão em andamento e limite atingido (`05-Sessao.png`, `36-LimiteAtingido.png`).

| Token | Hex |
|---|---|
| `fundoEscuro` | `#0E1220` |
| `superficieEscura` | `#161B2C` |
| `bordaEscura` | `#262C40` |
| `trilhoEscuro` | `#1F2539` |
| `chipEscuro` | `#1A2033` |
| `textoEscuro` | `#F2F4FA` |
| `textoEscuro2` | `#DDE1EC` |
| `textoEscuroSuave` | `#9AA3BA` |
| `primariaNoEscuro` | `#7C8BFF` (botão com texto `#0E1220`) |

### 2.4 Cores das matérias (nova paleta)

A paleta antiga (`paletaCoresMateria` em `seletor_cor.dart`) tem cores saturadas que competem com as cores de função. Nova paleta, com o tom claro e a cor de texto calculados para contraste ≥ 4,5:1:

| Nome | Cor | Tom claro (fundo) | Texto sobre o tom claro |
|---|---|---|---|
| Azul | `#4263EB` | `#E8ECFD` | `#324AB0` |
| Ciano | `#1098AD` | `#E2F3F5` | `#0C7282` |
| Verde | `#2F9E44` | `#E6F3E9` | `#237633` |
| Lima | `#74B816` | `#EEF6E3` | `#4B780E` |
| Âmbar | `#F59F00` | `#FEF3E0` | `#956100` |
| Laranja | `#E8590C` | `#FCEBE2` | `#AE4309` |
| Rosa | `#D6336C` | `#FAE7ED` | `#A02651` |
| Grafite | `#495057` | `#E9EAEB` | `#373C41` |

- Violeta **não** está na paleta: é reservado para IA.
- A cor da matéria aparece como: ponto de 8–10 px, barra lateral de 4 px no histórico, ou ícone sobre o tom claro. **Nunca** como fundo de tela inteira.
- 🆕 **Matérias já salvas** usam a paleta antiga. Antes de trocar, verifique no back-end se a cor é validada contra uma lista. Sugestão de conversão só na exibição: `#E53935`→Rosa, `#FB8C00`→Laranja, `#FDD835`→Âmbar, `#43A047`→Verde, `#00ACC1`→Ciano, `#1E88E5`→Azul, `#5E35B1`→Grafite, `#D81B60`→Rosa.

### 2.5 Mapa de estados (use sempre estas combinações)

**Situação da sessão** (`SituacaoSessao` em `regras_sessao.dart`):

| Situação | Fundo | Texto |
|---|---|---|
| Agendada, Cancelada | `trilho` `#EEF0F5` | `texto2` `#3A4254` |
| Hora de começar, Em andamento | `primaria` `#3346D3` (ou `primariaSuave`) | branco (ou `primariaTextoSuave`) |
| Atrasada, Tempo esgotado | `chamaSuave` `#FFF1E6` | `#8A3C07` |
| Limite atingido | `chamaSuave` (no escuro: `#3A220E` com texto `#FDBA8C`) | `#8A3C07` |
| Concluída | `sucessoSuave` `#E7F7F0` | `sucessoForte` `#046C4E` |
| Perdida | `erroSuave` `#FDECEC` | `erroTexto` `#B42318` |

> Mudança importante: hoje "Atrasada" e "Perdida" usam a mesma cor de erro. No design, **Atrasada é laranja** (ainda dá tempo) e **Perdida é coral** (já passou).

**Nível de domínio** (proposta; confirme com o autor antes de fixar os limites):

| Faixa | Rótulo | Barra | Chip (fundo / texto) |
|---|---|---|---|
| 0–39% | Iniciante | `erro` `#DC3D43` | `#FDECEC` / `#B42318` |
| 40–74% | Em progresso | `chama` `#F2711C` | `#FFF1E6` / `#9A4309` |
| 75%+ | Dominado | `sucesso` `#0E9F6E` | `#E7F7F0` / `#046C4E` |
| sem dados | Novo / Ainda não estudado | — | `#EEF0F5` / `#586174` |

**Avaliação do flashcard** (`botoes_qualidade.dart`), 4 botões lado a lado, altura 68, com o rótulo em cima e o intervalo embaixo:

| Botão | Fundo | Texto |
|---|---|---|
| Não lembrei | `#FDECEC` | `#B42318` |
| Difícil | `#FFF1E6` | `#8A3C07` |
| Bom | `#3346D3` | branco (intervalo em `#DCE1FF`) |
| Fácil | `#046C4E` | branco (intervalo em `#CFF3E4`) |

🆕 O intervalo embaixo do rótulo ("amanhã", "2 dias"…) só deve aparecer se o app tiver como calcular a próxima data. Se não tiver, mostre apenas o rótulo.

**Nível de dificuldade** (Bloco 15; `Dificuldade` em `core/theme/dificuldade.dart`), etiqueta nas listas de flashcards e questionários:

| Nível | Fundo | Texto |
|---|---|---|
| Fácil | `sucessoSuave` | `sucessoForte` |
| Médio | `chamaSuave` | `chamaTexto` |
| Difícil | `erroSuave` | `erroTexto` |
| Não informada (itens antigos) | `trilho` | `textoSuave` |

**Questões no resultado:** correta = `sucessoSuave`/`sucessoForte` + ícone ✓; errada = `erroSuave`/`erroTexto` + ícone ✕; em branco = `trilho`/`texto2` + ícone —.

## 3. Tipografia

Fontes: **Plus Jakarta Sans** (títulos, números, botões) e **Inter** (texto corrido, campos, rótulos).
⚠️ Exige adicionar fonte ao projeto. Opções (pergunte ao autor qual prefere):
- **A)** pacote `google_fonts` (mais simples);
- **B)** baixar os `.ttf` do Google Fonts para `frontend/assets/fonts/` e declarar no `pubspec.yaml` (sem pacote novo; funciona offline).

| Papel (`TextTheme`) | Fonte | Peso | Tamanho / altura de linha | Onde aparece |
|---|---|---|---|---|
| `displayLarge` | Jakarta | 700 | 60 / 1.0, números tabulares | Timer da sessão |
| `displaySmall` | Jakarta | 800 | 34 | Percentual do resultado |
| `headlineMedium` | Jakarta | 800 | 26–28, `letterSpacing -0.02em` | Título de aba ("Olá, Gabriel!", "Agenda") |
| `headlineSmall` | Jakarta | 800 | 22–24 | Título de detalhe (anotação, sessão) |
| `titleLarge` | Jakarta | 700 | 18–20 | Título de seção, AppBar, diálogo |
| `titleMedium` | Inter | 600 | 15 | Nome em cartões/listas |
| `bodyLarge` | Inter | 400 | 16 / 1.6–1.7 | Conteúdo de anotação, resposta do flashcard |
| `bodyMedium` | Inter | 400 | 14–15 / 1.5 | Texto padrão |
| `bodySmall` | Inter | 400 | 12–13 | Legendas, datas (cor `textoSuave`) |
| `labelLarge` | Jakarta | 700 | 15–16 | Texto de botões |
| `labelMedium` | Inter | 600–700 | 12 | Etiquetas/chips |
| `labelSmall` (sobrelinha) | Inter | 700 | 12–13, MAIÚSCULAS, `letterSpacing 0.06em` | "HOJE", "PERÍODO", "PERGUNTA" |

Números que mudam (timer, contadores): `FontFeature.tabularFigures()`.

## 4. Espaçamento, raios, bordas e sombras

- **Espaçamento:** múltiplos de 4. Margem lateral das telas: **20** (celular). Espaço entre cartões: **10–12**. Padding de cartão: **14–18**; cartões de destaque: **20–24**.
- **Raios:** campos e botões **14**; cartões de lista **18**; cartões de destaque e seções **20–24**; folhas inferiores **28** (só em cima); diálogos **28**; chips/etiquetas **999** (pílula); ícone em quadrado **12–14**; seletor de abas **16** (por fora) / **12** (por dentro).
- **Bordas:** cartões com borda `1px #E4E7EF` e **sem sombra**. Campos com borda `1.5px #CBD1E1`; em foco `2px primaria`; com erro `2px erro`.
- **Sombra:** só nos FABs: `0 6px 16px` da própria cor com 30% de opacidade. A aba ativa do seletor segmentado usa `0 1px 3px rgba(18,24,38,0.08)`.

## 5. Ícones

**Um único estilo**: traço (linha) de 1,75–2 px, cantos arredondados. Não misture ícones contornados e preenchidos do Material.

- Correspondência exata com o design: pacote **`lucide_icons_flutter`** (⚠️ pacote novo, pergunte ao autor).
- Sem pacote novo: use as variantes **`_rounded`** / **`_outlined`** do Material, sempre da mesma família.

| Conceito | Lucide | Material (alternativa) | Cor padrão |
|---|---|---|---|
| Início | `house` | `home_rounded` | navegação |
| Estudar | `book_open` | `menu_book_rounded` | navegação |
| Agenda | `calendar` | `calendar_today_rounded` | navegação |
| Assistente (IA) | `sparkles` | `auto_awesome_rounded` | **sempre `ia`** |
| Flashcards | `layers` / `copy` | `style_rounded` | `ia` |
| Questionário | `list_checks` | `checklist_rounded` | `ia` |
| Sequência | `flame` | `local_fire_department_rounded` | `chama` |
| Metas | `target` | `track_changes_rounded` | `sucesso` |
| Timer | `timer` | `timer_outlined` | neutro |
| Anotações | `file_text` | `description_outlined` | neutro |
| Domínio | `chart_line` | `insights_rounded` | neutro |
| Notificações | `bell` | `notifications_none_rounded` | neutro |
| Perfil | `user` | `person_outline_rounded` | neutro |
| Estudar agora | `circle_play` | `play_circle_outline_rounded` | `primaria` |
| Enviar | `send` | `send_rounded` | — |
| Histórico | `history` | `history_rounded` | — |
| Filtros | `list_filter` | `filter_list_rounded` | — |
| Voltar / fechar | `chevron_left` / `x` | `arrow_back_ios_new_rounded` / `close_rounded` | — |

Ícones de tela cheia (estados vazios) ficam dentro de um quadrado de 104–112 px, raio 34–36, no tom suave da cor da função.

**Logo:** um "S" de traço contínuo com uma faísca, em branco sobre quadrado azul (raio ~28% do lado). Substitui `Icons.psychology_alt` na splash, no login e no ícone do app. O traço exato está em `fonte-html/Main.dc.html` (primeiro `<svg>`); para o Flutter, gere um SVG/PNG a partir dele (🆕 pode exigir `flutter_svg` ou um PNG em `assets/`, então pergunte ao autor).

## 6. Componentes

| Componente | Especificação |
|---|---|
| **Botão principal** | Altura 52–56, raio 14–16, `primaria`, texto Jakarta 700 16 branco. Ícone opcional à esquerda. Largura total em formulários. |
| **Botão secundário** | Mesma altura, fundo branco, borda `1.5px #CBD1E1`, texto `tinta`. |
| **Botão de IA** | Igual ao principal com fundo `ia`, ou na versão suave (`iaSuave` + texto `iaTexto`). Sempre com o ícone de brilho. |
| **Botão destrutivo** | Texto: `erroTexto` sem fundo. Confirmação final: fundo `erroBotao`. |
| **Botão de texto** | Texto `primaria` 700, sem fundo, área de toque ≥ 44. |
| **Botão de ícone** | Quadrado 44×44, raio 14, fundo branco, borda `#E4E7EF`, ícone 20 `texto2`. Usado no AppBar (voltar, editar, histórico). |
| **FAB** | Estendido, altura 56, raio 18, `primaria` (ou `ia` para gerar), sombra colorida. |
| **AppBar** | Sem fundo próprio (usa `fundo`), sem elevação. Botão de ícone quadrado à esquerda + título `titleLarge`. Em telas de assunto: sobrelinha com a matéria na cor dela + nome do assunto. |
| **Título de aba (raiz)** | Sem AppBar: `headlineMedium` alinhado à esquerda, margem superior 20. |
| **Campo de texto** | Rótulo **acima** do campo (13, 600, `texto2`), altura 50–52, raio 14, fundo branco. Erro: borda coral + mensagem com ícone embaixo. |
| **Cartão de lista** | Fundo branco, borda `#E4E7EF`, raio 18, padding 14–16. Ícone/avatar 40–44 à esquerda (quadrado raio 12–13, tom claro), conteúdo, ação à direita. |
| **Cartão de destaque** | Fundo `primaria` com texto branco (sugestão de hoje, revisões pendentes, próxima sessão). Máximo **1 por tela**. |
| **Seletor de abas** | Segmentado: fundo `abasFundo`, padding 4, aba ativa branca com sombra leve, altura 40. Substitui o `TabBar` sublinhado. |
| **Chip de filtro** | Altura 40, raio 12, borda `1.5px #CBD1E1`. Ativo: borda `primaria` + fundo `primariaSuave` + ✓. Removível: texto + ✕. |
| **Etiqueta de status** | Pílula, padding 5×10, texto 12 700. Cores na seção 2.5. |
| **Barra de progresso** | Altura 8 (lista) ou 10 (destaque), raio 4–5, trilho `trilho`, cor conforme o nível. |
| **Anel de progresso** | Traço 8–14, ponta arredondada, trilho no tom suave da mesma cor, percentual no centro (Jakarta 700). |
| **Navegação inferior** | Altura 84, fundo branco, borda superior. Item ativo: ícone dentro de pílula 56×32 `primariaSuave`, rótulo 12 700 `primaria`. Inativos: `textoSuave`. O ícone do Assistente é **sempre violeta**. Rótulo "Chat" → **"Assistente"**. |
| **Menu lateral (≥ 600 px)** | Largura ~232, fundo branco, logo no topo, itens de altura 48 com raio 14 (ativo em `primariaSuave`), cartão do perfil no rodapé. Substitui o `NavigationRail`. |
| **Folha inferior** | Raio 28 em cima, alça 40×5 `#D5D9E3`, padding 20–24. Usada em filtros, "Estudar agora", gerar com IA, nova conversa. |
| **Diálogo** | Raio 28, padding 24, ícone em quadrado no topo quando for aviso. Botões: Cancelar (texto ou secundário) + ação (principal). |
| **Estado vazio** | Ícone grande em quadrado suave + título `titleLarge` + texto 14 + botão. Centralizado. |
| **Carregando com IA** | Diálogo com ícone de brilho em quadrado violeta, barra indeterminada violeta e "esqueletos" dos itens sendo gerados. |
| **Bolhas do chat** | Usuário: `primaria`, raio 20 (canto inferior direito 6). IA: branca com borda, avatar violeta 32 à esquerda, canto superior esquerdo 6. Ações da IA em botões `iaSuave`. |
| **Avisos inline** | Informativo: `primariaSuave` + ícone azul. Atenção: `chamaSuave`. Erro: `erroSuave`. Raio 16, padding 14. |

## 7. Mapa tela → código

Abra a imagem antes de cada tela. "🆕" = exige lógica nova: pergunte antes.

| Imagem | Arquivo(s) Dart | Observações |
|---|---|---|
| `01-Main.png` | `core/theme/` | Sistema visual completo (referência geral) |
| `02-Login.png` | `auth/.../login_screen.dart`, `cabecalho_auth.dart` | Topo azul com logo e frase; formulário num cartão sobreposto |
| `03-Inicio.png` | `dashboard/.../inicio_screen.dart`, `cartao_sequencia.dart`, `cartao_dominio_materia.dart`, `metas/.../cartao_metas.dart`, `sessoes/.../botao_estudar_agora.dart` | Saudação com data; sequência e meta lado a lado; lista de domínio com chip de nível. 🆕 "Sugestão de hoje" (matéria de menor domínio + cards vencendo) |
| `04-Revisao.png`, `22-RevisaoPergunta.png` | `flashcards/.../revisao_screen.dart`, `cartao_flashcard.dart`, `botoes_qualidade.dart` | Progresso no topo; selo "Gerado por IA"; botões coloridos (2.5) |
| `05-Sessao.png` | `sessoes/.../sessao_screen.dart`, `relogio_sessao.dart` | Modo foco escuro; anel de 272 px; frase motivacional. 🆕 frase com sequência/meta |
| `06-Chat.png`, `43-ChatLimite.png` | `chat/.../chat_screen.dart`, `bolha_mensagem.dart`, `campo_mensagem.dart`, `aviso_limite_diario.dart` | Cabeçalho com assunto ligado; aviso de limite laranja no lugar do campo (mantendo o texto digitado). 🆕 contador "12 de 20 mensagens" e chips de sugestão |
| `07-Splash.png` | `auth/.../splash_screen.dart` | Fundo azul, logo, barra de carregamento |
| `08-Cadastro.png` | `cadastro_screen.dart` | 🆕 indicador de força da senha |
| `09-EsqueciSenha.png`, `10-RedefinirSenha.png` | `esqueci_senha_screen.dart`, `redefinir_senha_screen.dart`, `botao_reenviar_codigo.dart` | 🆕 código em 6 caixinhas (hoje é um campo só) |
| `11-Estudar.png` | `materias/.../estudar_screen.dart`, `cartao_materia.dart` | Cartão violeta "Revisão do dia"; ícone da matéria no tom claro |
| `12-NovaMateria.png` | `materia_form_dialog.dart`, `seletor_cor.dart` | Nova paleta (2.4) e prévia |
| `13-Assuntos.png` | `assuntos_screen.dart`, `assunto_form_dialog.dart` | Cabeçalho no tom da matéria com domínio médio; chip de % por assunto |
| `14..16-Assunto*.png` | `assunto_screen.dart`, `flashcards_aba.dart`, `item_flashcard.dart`, `questionarios_aba.dart`, `anotacoes_aba.dart` | Abas segmentadas na ordem Anotações · Flashcards · Questionários; FAB violeta para gerar |
| `17-AnotacaoDetalhe.png`, `18-AnotacaoForm.png` | `anotacao_detalhe_screen.dart`, `anotacao_form_screen.dart` | Leitura confortável (16/1.7); Salvar no topo |
| `19-DominioMateria.png` | `dominio_materia_screen.dart`, `item_dominio_assunto.dart` | Anel com domínio médio; aviso laranja "Domínio caindo" |
| `20-GerarQuantidade.png` | `shared/widgets/dialogo_quantidade.dart` | Folha inferior com seletor −/+ e atalhos (5/10/20/máx). Mínimo e máximo vêm do código atual. Bloco 15: abaixo, seção "Nível de dificuldade" com 3 botões no mesmo estilo dos atalhos (selecionado em `iaSuave`/`iaTexto`, borda `ia`; padrão Médio) e uma linha de descrição (Taxonomia de Bloom) do nível escolhido. Estilo de banca (só questionários): seção "Estilo de banca (opcional)" com dropdown (Nenhuma, Cebraspe, FGV, FCC, Vunesp, Cesgranrio, INEP (ENEM), Outra); em "Outra", campo "Nome da banca" (sem ano) e, com nome, "Formato das alternativas" (A–D, A–E, Certo/Errado) nos mesmos botões; linha de descrição do formato. Folha rolável. Botões em `shared/widgets/botao_opcao.dart`, seção em `secao_estilo_banca.dart` |
| `21-GerandoIA.png` | `shared/widgets/carregando_ia.dart` | Mesmo texto atual, visual violeta |
| `23-RevisaoConcluida.png` | `resumo_revisao.dart` | Contadores lembrou / voltam amanhã. 🆕 faixa da sequência |
| `24-Questionario.png` | `responder_questionario_screen.dart`, `cartao_questao.dart` | Alternativas como cartões A–D; barra inferior fixa com progresso + Enviar |
| `25-Resultado.png`, `26-Correcao.png` | `resultado_questionario_view.dart`, `cartao_correcao.dart` | Anel com %; 🆕 grade de questões que abre a correção; explicação em `iaSuave` |
| `27-AgendaProximas.png`, `28-AgendaVazia.png` | `agenda_screen.dart`, `aba_proximas.dart`, `cartao_sessao.dart`, `etiqueta_situacao.dart`, `cartao_em_andamento.dart` | Agrupado por dia; horário à esquerda; cores de situação (2.5) |
| `29-Historico.png` | `aba_historico.dart`, `resumo_historico.dart` | Barra compacta de filtros + 2 cartões de resumo + lista com barra lateral na cor da matéria |
| `30-HistoricoFiltros.png` | `barra_filtros_historico.dart` | Filtros em **folha inferior** (Período, Matéria, Status). Hoje aplicam na hora pela URL: mantenha isso. 🆕 botão "Mostrar N sessões" (exige o total; sem ele, use "Ver resultados") |
| `31-HistoricoPeriodo.png` | `barra_filtros_historico.dart` (`showDateRangePicker`) | Estilizar o seletor de período com o tema (`DatePickerThemeData`) |
| `32-HistoricoVazio.png` | `aba_historico.dart` | Chips removíveis dos filtros ativos + estado vazio + "Limpar filtros" |
| `33-AgendarSessao.png` | `sessao_form_screen.dart` | Data e hora lado a lado; 🆕 duração em chips (hoje é um dropdown; pode manter o dropdown com o novo estilo) |
| `34-EstudarAgoraFolha.png` | `folha_estudar_agora.dart` | Assuntos agrupados por matéria (ponto colorido), rodapé fixo com a seleção + Iniciar. 🆕 % de domínio por assunto |
| `35-SessaoAgendada.png` | `sessao_screen.dart`, `cabecalho_sessao.dart`, `acoes_sessao.dart` | 3 blocos (data, horário, duração); "Cancelar sessão" em texto coral |
| `36-LimiteAtingido.png` | `escolha_teto.dart` | Modo foco escuro; textos atuais do código |
| `37-Metas.png` | `metas/.../dialogo_metas.dart` | 🆕 atalhos de minutos e o texto "= 5 h por semana" |
| `38-Notificacoes.png` | `notificacoes_screen.dart`, `cartao_notificacao.dart` | Ícone por tipo: lembrete = azul, atrasada = laranja, perdida = coral, sequência = chama. Não lidas com borda azul + "Nova" |
| `39-Perfil.png`, `40-AlterarSenha.png`, `41-ExcluirConta.png` | `perfil_screen.dart`, `formulario_nome.dart`, `alterar_senha_screen.dart`, `dialogo_excluir_conta.dart` | Opções agrupadas num cartão; "Excluir conta" em coral |
| `42-NovaConversa.png` | `chat/.../dialogo_nova_conversa.dart` | Folha inferior violeta |
| `44-WebInicio.png`, `45-WebHistorico.png` | `shell/.../shell_screen.dart` + telas | Menu lateral com rótulos; conteúdo em grade; histórico com filtros numa coluna fixa e tabela |

## 8. Tokens em Dart (ponto de partida)

```dart
// core/theme/app_cores.dart
import 'package:flutter/material.dart';

abstract final class AppCores {
  // Função
  static const primaria = Color(0xFF3346D3);
  static const primariaEscura = Color(0xFF2536A8);
  static const primariaSuave = Color(0xFFEEF0FD);
  static const primariaTextoSuave = Color(0xFF24317F);
  static const sucesso = Color(0xFF0E9F6E);
  static const sucessoTexto = Color(0xFF047857);
  static const sucessoForte = Color(0xFF046C4E);
  static const sucessoSuave = Color(0xFFE7F7F0);
  static const chama = Color(0xFFF2711C);
  static const chamaTexto = Color(0xFF9A4309);
  static const chamaSuave = Color(0xFFFFF1E6);
  static const ia = Color(0xFF7A5AF8);
  static const iaTexto = Color(0xFF5B3FD6);
  static const iaSuave = Color(0xFFF2EEFF);
  static const erro = Color(0xFFDC3D43);
  static const erroTexto = Color(0xFFB42318);
  static const erroSuave = Color(0xFFFDECEC);
  static const erroBotao = Color(0xFFC62F35);
  // Neutros
  static const tinta = Color(0xFF121826);
  static const texto2 = Color(0xFF3A4254);
  static const textoSuave = Color(0xFF586174);
  static const bordaCampo = Color(0xFFCBD1E1);
  static const borda = Color(0xFFE4E7EF);
  static const trilho = Color(0xFFEEF0F5);
  static const abasFundo = Color(0xFFE9EBF2);
  static const fundo = Color(0xFFF5F6FA);
  static const superficie = Color(0xFFFFFFFF);
  // Escuro / modo foco
  static const fundoEscuro = Color(0xFF0E1220);
  static const superficieEscura = Color(0xFF161B2C);
  static const bordaEscura = Color(0xFF262C40);
  static const trilhoEscuro = Color(0xFF1F2539);
  static const textoEscuro = Color(0xFFF2F4FA);
  static const textoEscuroSuave = Color(0xFF9AA3BA);
  static const primariaNoEscuro = Color(0xFF7C8BFF);
}
```

Recomendação de arquitetura (para defender na banca):
- `ColorScheme` montado **à mão** (não `fromSeed`) com `primary`, `onPrimary`, `primaryContainer`, `error`, `surface`, `outline`, `outlineVariant` etc. a partir dos tokens.
- As cores que o Material não tem (sucesso, chama, IA, níveis de domínio, situações de sessão) num **`ThemeExtension<CoresStudyMind>`**, com versões clara e escura. Assim as telas leem `Theme.of(context).extension<CoresStudyMind>()!` e nada fica com cor fixa espalhada.
- Os mapas de estado (situação → cores, nível de domínio → cores) como **funções puras testáveis** (ex.: `coresDaSituacao(SituacaoSessao)`), com testes unitários.
