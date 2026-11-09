/// Caminhos das rotas do app, num só lugar para evitar textos soltos.
abstract final class Rotas {
  static const splash = '/splash';

  // A Splash recebe estes parâmetros quando o toque no push abre o app.
  static const parametroPushTipo = 'tipo';
  static const parametroPushSessao = 'id_sessao';

  static const login = '/login';
  static const cadastro = '/cadastro';

  // Recuperação de senha. O e-mail vai na query para a tela do código
  // sobreviver à recarga da página no navegador.
  static const esqueciSenha = '/esqueci-senha';
  static const redefinirSenha = '$esqueciSenha/codigo';
  static const parametroEmail = 'email';
  static const parametroSenhaRedefinida = 'senha_redefinida';

  /// Tela de pedir o código, já com o e-mail digitado no login (se houver).
  static String esqueciSenhaCom(String? email) => Uri(
    path: esqueciSenha,
    queryParameters: email == null || email.isEmpty
        ? null
        : {parametroEmail: email},
  ).toString();

  static String redefinirSenhaPara(String email) => Uri(
    path: redefinirSenha,
    queryParameters: {parametroEmail: email},
  ).toString();

  /// Login com o aviso "senha redefinida".
  static const loginSenhaRedefinida = '$login?$parametroSenhaRedefinida=1';

  static const inicio = '/inicio';
  static const estudar = '/estudar';
  static const agenda = '/agenda';
  static const chat = '/chat';

  /// Lista de notificações (aninhada na aba Início, onde fica o sino).
  static const notificacoes = '$inicio/notificacoes';

  /// Questionário gerado pelo chat (aninhado na aba Chat). Não leva matéria
  /// nem assunto: o chat só conhece o id do questionário.
  static String questionarioDoChat(int questionarioId) =>
      '$chat/questionarios/$questionarioId';

  /// Detalhamento do domínio de uma matéria (aninhada na aba Início).
  static String dominioMateria(int materiaId) => '$inicio/materias/$materiaId';

  /// Desempenho × tempo de resposta (aninhada na aba Início). Os [filtros]
  /// (`semanas`, `materia`, `tipo`, `dificuldade`) vão na URL e sobrevivem
  /// à recarga da página; sem eles, vale "8 semanas, tudo".
  static String desempenho([Map<String, String> filtros = const {}]) => Uri(
    path: '$inicio/desempenho',
    queryParameters: filtros.isEmpty ? null : filtros,
  ).toString();

  // Rotas aninhadas da aba Estudar. Os ids na URL permitem reconstruir a tela
  // após recarregar a página no navegador.
  static String materia(int materiaId) => '$estudar/materias/$materiaId';

  static String assunto(int materiaId, int assuntoId) =>
      '${materia(materiaId)}/assuntos/$assuntoId';

  /// Tela do assunto já numa aba (`anotacoes`, `flashcards` ou
  /// `questionarios`). A aba vai na URL para sobreviver à recarga no navegador.
  static String assuntoNaAba(int materiaId, int assuntoId, String aba) =>
      '${assunto(materiaId, assuntoId)}?aba=$aba';

  static String questionario(
    int materiaId,
    int assuntoId,
    int questionarioId,
  ) => '${assunto(materiaId, assuntoId)}/questionarios/$questionarioId';

  /// Revisão de flashcards. Sem [assuntoId], é a fila do dia inteira; com
  /// ele, só os cards daquele assunto. [materiaId] serve só para o título.
  static String revisao({int? materiaId, int? assuntoId}) {
    final parametros = {
      if (materiaId != null) 'materia': '$materiaId',
      if (assuntoId != null) 'assunto': '$assuntoId',
    };
    return Uri(
      path: '$estudar/revisao',
      queryParameters: parametros.isEmpty ? null : parametros,
    ).toString();
  }

  static String novaAnotacao(int materiaId, int assuntoId) =>
      '${assunto(materiaId, assuntoId)}/anotacoes/nova';

  static String anotacao(int materiaId, int assuntoId, int anotacaoId) =>
      '${assunto(materiaId, assuntoId)}/anotacoes/$anotacaoId';

  static String editarAnotacao(int materiaId, int assuntoId, int anotacaoId) =>
      '${anotacao(materiaId, assuntoId, anotacaoId)}/editar';

  // Rotas aninhadas da aba Agenda. O id na URL permite reconstruir o timer
  // após recarregar a página (o tempo vem do `iniciada_em` da API).
  static const novaSessao = '$agenda/nova';

  static String sessao(int sessaoId) => '$agenda/sessoes/$sessaoId';

  /// Aba "Histórico" da Agenda (`?aba=historico`). Os [filtros]
  /// (`materia`, `status`, `periodo`, `de`, `ate`) vão na URL e sobrevivem à
  /// recarga da página; sem eles, vale "últimos 30 dias".
  static const abaHistorico = 'historico';

  static String historico([Map<String, String> filtros = const {}]) => Uri(
    path: agenda,
    queryParameters: {'aba': abaHistorico, ...filtros},
  ).toString();

  /// Histórico já filtrado por uma matéria (botão "Ver histórico").
  static String historicoDaMateria(int materiaId) =>
      historico({'materia': '$materiaId'});

  // Perfil (US04): fora das abas, em tela cheia, aberto pelo ícone do
  // AppBar de qualquer aba. Voltar devolve à aba de origem.
  static const perfil = '/perfil';
  static const alterarSenha = '$perfil/senha';
  static const alterarEmail = '$perfil/email';

  /// Rotas acessíveis sem estar logado.
  static const publicas = {login, cadastro, esqueciSenha, redefinirSenha};
}
