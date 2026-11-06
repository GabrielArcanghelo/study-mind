import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/utils/validadores.dart';

void main() {
  group('nomeDaBanca (campo "Outra" da geração de questionário)', () {
    test('em branco é válido (questionário genérico)', () {
      expect(Validadores.nomeDaBanca(null), isNull);
      expect(Validadores.nomeDaBanca('   '), isNull);
    });

    test('aceita o nome da banca até 100 caracteres', () {
      expect(Validadores.nomeDaBanca('IBFC'), isNull);
      expect(Validadores.nomeDaBanca('x' * 100), isNull);
      expect(
        Validadores.nomeDaBanca('x' * 101),
        'Use no máximo 100 caracteres.',
      );
    });

    test('recusa ano ou edição', () {
      for (final valor in ['FGV 2019', 'IBFC2023', 'Cebraspe - 2024']) {
        expect(
          Validadores.nomeDaBanca(valor),
          'Informe só o nome da banca, sem ano ou edição.',
        );
      }
    });
  });

  group('quantidadeEntre (limites da geração com IA)', () {
    final flashcards = Validadores.quantidadeEntre(1, 30);
    final questoes = Validadores.quantidadeEntre(1, 20);

    test('aceita os extremos da faixa', () {
      expect(flashcards('1'), isNull);
      expect(flashcards('30'), isNull);
      expect(questoes(' 20 '), isNull);
    });

    test('recusa fora da faixa', () {
      expect(flashcards('0'), 'A quantidade deve ser entre 1 e 30.');
      expect(flashcards('31'), 'A quantidade deve ser entre 1 e 30.');
      expect(questoes('21'), 'A quantidade deve ser entre 1 e 20.');
    });

    test('recusa vazio e texto que não é inteiro', () {
      expect(flashcards(''), 'Informe a quantidade.');
      expect(flashcards(null), 'Informe a quantidade.');
      expect(flashcards('2.5'), 'Informe um número inteiro.');
    });
  });

  group('email', () {
    test('aceita e-mail válido, mesmo com espaços nas pontas', () {
      expect(Validadores.email(' maria@exemplo.com '), isNull);
    });

    test('recusa vazio e formatos inválidos', () {
      expect(Validadores.email(''), 'Informe o e-mail.');
      expect(Validadores.email('maria'), 'Informe um e-mail válido.');
      expect(Validadores.email('maria@exemplo'), 'Informe um e-mail válido.');
      expect(
        Validadores.email('ma ria@exemplo.com'),
        'Informe um e-mail válido.',
      );
    });
  });

  group('senhaAtual (Perfil)', () {
    test('só exige preenchimento: quem confere é o back-end', () {
      expect(Validadores.senhaAtual(null), 'Informe a senha atual.');
      expect(Validadores.senhaAtual(''), 'Informe a senha atual.');
      expect(Validadores.senhaAtual('1'), isNull);
    });
  });

  group('senhaNova', () {
    test('exige pelo menos 6 caracteres', () {
      expect(Validadores.senhaNova(''), 'Informe a senha.');
      expect(Validadores.senhaNova('12345'), isNotNull);
      expect(Validadores.senhaNova('123456'), isNull);
    });
  });

  group('matérias, assuntos e anotações', () {
    test('nomeMateria recusa vazio, só espaços e mais de 100 caracteres', () {
      expect(Validadores.nomeMateria(null), 'Informe o nome da matéria.');
      expect(Validadores.nomeMateria('   '), 'Informe o nome da matéria.');
      expect(Validadores.nomeMateria('a' * 101), isNotNull);
      expect(Validadores.nomeMateria('a' * 100), isNull);
    });

    test('nomeAssunto aceita até 150 caracteres', () {
      expect(Validadores.nomeAssunto(''), 'Informe o nome do assunto.');
      expect(Validadores.nomeAssunto('a' * 151), isNotNull);
      expect(Validadores.nomeAssunto('a' * 150), isNull);
    });

    test('tituloAnotacao aceita até 150 caracteres', () {
      expect(Validadores.tituloAnotacao(' '), 'Informe o título da anotação.');
      expect(Validadores.tituloAnotacao('a' * 151), isNotNull);
      expect(Validadores.tituloAnotacao('Resumo'), isNull);
    });

    test('conteudoAnotacao só exige texto', () {
      expect(
        Validadores.conteudoAnotacao('  \n '),
        'Escreva o conteúdo da anotação.',
      );
      expect(Validadores.conteudoAnotacao('a' * 5000), isNull);
    });
  });

  test('senhaLogin só exige preenchimento', () {
    expect(Validadores.senhaLogin(''), 'Informe a senha.');
    expect(Validadores.senhaLogin('1'), isNull);
  });

  test('nome é obrigatório e limitado a 120 caracteres', () {
    expect(Validadores.nome('   '), 'Informe seu nome.');
    expect(Validadores.nome('a' * 121), isNotNull);
    expect(Validadores.nome('Maria'), isNull);
  });

  test('codigoRedefinicao exige exatamente 6 dígitos', () {
    expect(Validadores.codigoRedefinicao(''), 'Informe o código.');
    expect(
      Validadores.codigoRedefinicao('12345'),
      'O código deve ter 6 dígitos.',
    );
    expect(Validadores.codigoRedefinicao('1234567'), isNotNull);
    expect(Validadores.codigoRedefinicao('12a456'), isNotNull);
    expect(Validadores.codigoRedefinicao(' 012345 '), isNull);
  });

  test('confirmacaoSenha compara com a senha digitada', () {
    final validar = Validadores.confirmacaoSenha(() => 'segredo');

    expect(validar(''), 'Confirme a senha.');
    expect(validar('outra'), 'As senhas não coincidem.');
    expect(validar('segredo'), isNull);
  });

  group('metaMinutos (limites do back-end)', () {
    final diaria = Validadores.metaMinutos(Validadores.limiteMetaDiaria);

    test('em branco é válido: significa sem meta', () {
      expect(diaria(''), isNull);
      expect(diaria('  '), isNull);
      expect(diaria(null), isNull);
    });

    test('aceita de 1 ao máximo', () {
      expect(diaria('1'), isNull);
      expect(diaria(' 720 '), isNull);
    });

    test('recusa zero, acima do máximo e texto', () {
      expect(diaria('0'), 'A meta deve ser entre 1 e 720 minutos.');
      expect(diaria('721'), isNotNull);
      expect(diaria('1,5'), 'Informe um número inteiro de minutos.');
      expect(
        Validadores.metaMinutos(Validadores.limiteMetaSemanal)('5040'),
        isNull,
      );
    });
  });
}
