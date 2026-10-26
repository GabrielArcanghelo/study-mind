import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/features/notificacoes/data/dispositivos_repository.dart';
import 'package:study_mind/features/notificacoes/data/registro_dispositivo.dart';

import '../../helpers/fakes.dart';

class _ProvedorFixo implements ProvedorTokenPush {
  const _ProvedorFixo(this.token);

  final String? token;

  @override
  Future<String?> obterToken() async => token;
}

({RegistroDispositivo registro, AdaptadorFalso adaptador}) _montar(
  ProvedorTokenPush provedor,
) {
  final adaptador = AdaptadorFalso(
    (_) async => const RespostaFalsa(201, {'id': 1}),
  );
  final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
    ..httpClientAdapter = adaptador;
  final registro = RegistroDispositivo(
    repositorio: DispositivosRepository(ApiClient(dio)),
    provedor: provedor,
    plataforma: PlataformaDispositivo.android,
  );
  return (registro: registro, adaptador: adaptador);
}

void main() {
  test('sem provedor de push (estado atual), nada vai à rede', () async {
    final (:registro, :adaptador) = _montar(const ProvedorTokenPushNulo());

    expect(await registro.sincronizar(), isFalse);
    expect(await registro.desregistrar(), isFalse);
    expect(adaptador.requisicoes, isEmpty);
  });

  test('com token, sincronizar registra o aparelho', () async {
    final (:registro, :adaptador) = _montar(const _ProvedorFixo('token-fcm'));

    expect(await registro.sincronizar(), isTrue);

    final requisicao = adaptador.requisicoes.single;
    expect(requisicao.path, '/dispositivos');
    expect(requisicao.data, {
      'token_fcm': 'token-fcm',
      'plataforma': 'android',
    });
  });

  test('token maior que o limite do back-end nem é enviado', () async {
    final (:registro, :adaptador) = _montar(_ProvedorFixo('x' * 256));

    expect(await registro.sincronizar(), isFalse);
    expect(adaptador.requisicoes, isEmpty);
  });

  test('desregistrar remove o token atual', () async {
    final (:registro, :adaptador) = _montar(const _ProvedorFixo('token-fcm'));

    await registro.desregistrar();

    final requisicao = adaptador.requisicoes.single;
    expect(requisicao.method, 'DELETE');
    expect(requisicao.data, {'token_fcm': 'token-fcm'});
  });
}
