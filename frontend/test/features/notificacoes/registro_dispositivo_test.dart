import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/core/api/api_client.dart';
import 'package:study_mind/features/notificacoes/data/dispositivos_repository.dart';
import 'package:study_mind/features/notificacoes/data/registro_dispositivo.dart';

import '../../helpers/fakes.dart';
import 'provedor_falso.dart';

class _ProvedorFixo extends ProvedorTokenPushNulo {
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

  group('removerDoAparelho', () {
    RegistroDispositivo montarCom(
      ProvedorTokenPush provedor,
      Future<RespostaFalsa> Function(RequestOptions) responder,
    ) {
      final dio = Dio(ApiClient.opcoesBase('http://servidor.teste'))
        ..httpClientAdapter = AdaptadorFalso(responder);
      return RegistroDispositivo(
        repositorio: DispositivosRepository(ApiClient(dio)),
        provedor: provedor,
        plataforma: PlataformaDispositivo.web,
      );
    }

    test('chama o DELETE e só depois invalida o token', () async {
      final provedor = ProvedorPushFalso();
      var apagadoNoDelete = -1;
      final registro = montarCom(provedor, (_) async {
        apagadoNoDelete = provedor.vezesApagado;
        return const RespostaFalsa(204);
      });

      await registro.removerDoAparelho();

      expect(apagadoNoDelete, 0);
      expect(provedor.vezesApagado, 1);
    });

    test('servidor fora do ar: não lança erro e invalida o token', () async {
      final provedor = ProvedorPushFalso();
      final registro = montarCom(
        provedor,
        (_) async => const RespostaFalsa(500, {'erro': 'Erro interno.'}),
      );

      await registro.removerDoAparelho();

      expect(provedor.vezesApagado, 1);
    });

    test('servidor travado: desiste no limite de tempo', () async {
      final nuncaResponde = Completer<RespostaFalsa>();
      final registro = montarCom(
        ProvedorPushFalso(),
        (_) => nuncaResponde.future,
      );

      await registro.removerDoAparelho(
        limite: const Duration(milliseconds: 10),
      );

      nuncaResponde.complete(const RespostaFalsa(204));
    });

    test('erro ao invalidar o token não sobe', () async {
      final registro = montarCom(
        _ProvedorQueFalhaAoApagar(),
        (_) async => const RespostaFalsa(204),
      );

      await registro.removerDoAparelho();
      await registro.apagarLocal();
    });
  });
}

class _ProvedorQueFalhaAoApagar extends ProvedorPushFalso {
  @override
  Future<void> apagar() async => throw StateError('Firebase indisponível');
}
