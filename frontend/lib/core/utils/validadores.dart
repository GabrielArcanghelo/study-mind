/// Validações dos formulários, com mensagens em português.
///
/// Cada função segue a assinatura do `validator` do `TextFormField`:
/// devolve `null` quando o valor é válido ou a mensagem de erro.
abstract final class Validadores {
  static const tamanhoMinimoSenha = 6;

  // Limites das colunas da tabela `usuarios` no back-end.
  static const tamanhoMaximoNome = 120;
  static const tamanhoMaximoEmail = 150;

  // Limites das colunas de matérias, assuntos e anotações no back-end.
  // O back-end não valida tamanho: acima disso o MySQL devolve erro 500.
  static const tamanhoMaximoNomeMateria = 100;
  static const tamanhoMaximoNomeAssunto = 150;
  static const tamanhoMaximoTituloAnotacao = 150;

  // O back-end recusa (400) título de sessão vazio ou com mais de 150.
  static const tamanhoMaximoTituloSessao = 150;

  // Limites das metas no back-end: diária até 12 h, semanal até 12 h × 7.
  static const limiteMetaDiaria = 720;
  static const limiteMetaSemanal = 5040;

  static final _formatoEmail = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  /// Mesma regra do back-end: exatamente 6 dígitos de 0 a 9.
  static const tamanhoCodigoRedefinicao = 6;
  static final _formatoCodigo = RegExp(r'^[0-9]{6}$');

  static String? nomeMateria(String? valor) => _textoObrigatorio(
    valor,
    vazio: 'Informe o nome da matéria.',
    limite: tamanhoMaximoNomeMateria,
    rotulo: 'O nome',
  );

  static String? nomeAssunto(String? valor) => _textoObrigatorio(
    valor,
    vazio: 'Informe o nome do assunto.',
    limite: tamanhoMaximoNomeAssunto,
    rotulo: 'O nome',
  );

  static String? tituloAnotacao(String? valor) => _textoObrigatorio(
    valor,
    vazio: 'Informe o título da anotação.',
    limite: tamanhoMaximoTituloAnotacao,
    rotulo: 'O título',
  );

  static String? tituloSessao(String? valor) => _textoObrigatorio(
    valor,
    vazio: 'Informe o título da sessão.',
    limite: tamanhoMaximoTituloSessao,
    rotulo: 'O título',
  );

  /// O conteúdo da anotação é `Text` no banco: só exigimos que não esteja vazio.
  static String? conteudoAnotacao(String? valor) {
    if ((valor?.trim() ?? '').isEmpty) return 'Escreva o conteúdo da anotação.';
    return null;
  }

  static String? _textoObrigatorio(
    String? valor, {
    required String vazio,
    required int limite,
    required String rotulo,
  }) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return vazio;
    if (texto.length > limite) {
      return '$rotulo deve ter no máximo $limite caracteres.';
    }
    return null;
  }

  static String? nome(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'Informe seu nome.';
    if (texto.length > tamanhoMaximoNome) {
      return 'O nome deve ter no máximo $tamanhoMaximoNome caracteres.';
    }
    return null;
  }

  static String? email(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'Informe o e-mail.';
    if (texto.length > tamanhoMaximoEmail) {
      return 'O e-mail deve ter no máximo $tamanhoMaximoEmail caracteres.';
    }
    if (!_formatoEmail.hasMatch(texto)) return 'Informe um e-mail válido.';
    return null;
  }

  /// No login só exigimos que a senha seja preenchida: quem decide se ela
  /// está certa é o back-end.
  static String? senhaLogin(String? valor) {
    if (valor == null || valor.isEmpty) return 'Informe a senha.';
    return null;
  }

  /// Senha atual (troca de senha e exclusão da conta no Perfil). Quem
  /// confere se está certa é o back-end.
  static String? senhaAtual(String? valor) {
    if (valor == null || valor.isEmpty) return 'Informe a senha atual.';
    return null;
  }

  /// Senha nova (cadastro, redefinição e troca no Perfil).
  static String? senhaNova(String? valor) {
    if (valor == null || valor.isEmpty) return 'Informe a senha.';
    if (valor.length < tamanhoMinimoSenha) {
      return 'A senha deve ter pelo menos $tamanhoMinimoSenha caracteres.';
    }
    return null;
  }

  /// Código de redefinição de senha recebido por e-mail.
  static String? codigoRedefinicao(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'Informe o código.';
    if (!_formatoCodigo.hasMatch(texto)) return 'O código deve ter 6 dígitos.';
    return null;
  }

  /// Quantidade de itens a gerar com IA (flashcards: 1–30; questões: 1–20).
  static String? Function(String?) quantidadeEntre(int minimo, int maximo) {
    return (valor) {
      final texto = valor?.trim() ?? '';
      if (texto.isEmpty) return 'Informe a quantidade.';
      final numero = int.tryParse(texto);
      if (numero == null) return 'Informe um número inteiro.';
      if (numero < minimo || numero > maximo) {
        return 'A quantidade deve ser entre $minimo e $maximo.';
      }
      return null;
    };
  }

  /// Nome da banca no campo "Outra", opcional: em branco o questionário é
  /// genérico. Mesma regra do back-end: até 100 caracteres e sem ano
  /// (quatro dígitos seguidos, como em "FGV 2019").
  static String? nomeDaBanca(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return null;
    if (texto.length > tamanhoMaximoBanca) {
      return 'Use no máximo $tamanhoMaximoBanca caracteres.';
    }
    if (_ano.hasMatch(texto)) {
      return 'Informe só o nome da banca, sem ano ou edição.';
    }
    return null;
  }

  static const tamanhoMaximoBanca = 100;
  static final _ano = RegExp(r'\d{4}');

  /// Meta em minutos, opcional: em branco significa "sem meta".
  static String? Function(String?) metaMinutos(int maximo) {
    return (valor) {
      final texto = valor?.trim() ?? '';
      if (texto.isEmpty) return null;
      final numero = int.tryParse(texto);
      if (numero == null) return 'Informe um número inteiro de minutos.';
      if (numero < 1 || numero > maximo) {
        return 'A meta deve ser entre 1 e $maximo minutos.';
      }
      return null;
    };
  }

  /// Recebe uma função que lê a senha digitada no momento da validação.
  static String? Function(String?) confirmacaoSenha(String Function() senha) {
    return (valor) {
      if (valor == null || valor.isEmpty) return 'Confirme a senha.';
      if (valor != senha()) return 'As senhas não coincidem.';
      return null;
    };
  }
}
