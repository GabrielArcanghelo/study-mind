import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/core/api/api_exception.dart';
import 'package:study_mind/features/auth/data/auth_repository.dart';

import '../../helpers/fakes.dart';

/// Repository real sobre um ApiClient que fala com um servidor falso.
({AuthRepository repositorio, AdaptadorFalso adaptador}) _montar(
  Future<RespostaFalsa> Function(RequestOptions) servidor,
) {
  final adaptador = AdaptadorFalso(servidor);
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  return (
    repositorio: AuthRepository(ApiClient(dio), TokenStorageFalso()),
    adaptador: adaptador,
  );
}

void main() {
  test(
    'solicitarCodigo faz POST em /auth/esqueci-senha e devolve a mensagem',
    () async {
      final cenario = _montar(
        (_) async =>
            const RespostaFalsa(200, {'mensagem': 'Se houver uma conta...'}),
      );

      final mensagem = await cenario.repositorio.solicitarCodigo(
        'ana@teste.com',
      );

      final requisicao = cenario.adaptador.requisicoes.single;
      expect(requisicao.method, 'POST');
      expect(requisicao.path, '/auth/esqueci-senha');
      expect(requisicao.data, {'email': 'ana@teste.com'});
      expect(mensagem, 'Se houver uma conta...');
    },
  );

  test('redefinirSenha envia email, codigo e nova_senha', () async {
    final cenario = _montar(
      (_) async => const RespostaFalsa(200, {
        'mensagem': 'Senha redefinida com sucesso.',
      }),
    );

    await cenario.repositorio.redefinirSenha(
      email: 'ana@teste.com',
      codigo: '012345',
      novaSenha: 'novaSenha1',
    );

    final requisicao = cenario.adaptador.requisicoes.single;
    expect(requisicao.path, '/auth/redefinir-senha');
    expect(requisicao.data, {
      'email': 'ana@teste.com',
      'codigo': '012345',
      'nova_senha': 'novaSenha1',
    });
  });

  test(
    'código inválido vira ApiException com a mensagem do back-end',
    () async {
      final cenario = _montar(
        (_) async =>
            const RespostaFalsa(400, {'erro': 'Código inválido ou expirado.'}),
      );

      await expectLater(
        cenario.repositorio.redefinirSenha(
          email: 'ana@teste.com',
          codigo: '000000',
          novaSenha: 'novaSenha1',
        ),
        throwsA(
          isA<ApiException>()
              .having(
                (e) => e.mensagem,
                'mensagem',
                'Código inválido ou expirado.',
              )
              .having((e) => e.statusCode, 'statusCode', 400),
        ),
      );
    },
  );
}
