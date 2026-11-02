import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:study_mind/features/notificacoes/data/cliente_fcm.dart';
import 'package:study_mind/features/notificacoes/data/models/mensagem_push.dart';
import 'package:study_mind/features/notificacoes/data/models/notificacao.dart';
import 'package:study_mind/features/notificacoes/data/provedor_token_push_firebase.dart';

/// Firebase simulado: `registrar` emite o FID, como o `register()` real.
class _ClienteFalso implements ClienteFcm {
  _ClienteFalso({
    this.estaDisponivel = true,
    this.permissaoAtual = PermissaoPush.concedida,
    this.fid = 'fid-1',
  });

  final bool estaDisponivel;
  PermissaoPush permissaoAtual;
  String? fid;
  int vezesRegistrado = 0;
  int vezesDesregistrado = 0;
  int vezesPedido = 0;

  final registros = StreamController<String>.broadcast();

  @override
  Future<bool> disponivel() async => estaDisponivel;

  @override
  Future<PermissaoPush> permissao() async => permissaoAtual;

  @override
  Future<PermissaoPush> pedirPermissao() async {
    vezesPedido++;
    return permissaoAtual;
  }

  @override
  Future<void> registrar() async {
    vezesRegistrado++;
    final atual = fid;
    if (atual != null) scheduleMicrotask(() => registros.add(atual));
  }

  @override
  Future<void> desregistrar() async => vezesDesregistrado++;

  @override
  Stream<String> get aoRegistrar => registros.stream;

  @override
  Stream<MensagemPush> get mensagens =>
      Stream.value(const MensagemPush(tipo: _tipoQualquer));

  @override
  Stream<MensagemPush> get aberturas => const Stream.empty();

  @override
  Future<MensagemPush?> aberturaInicial() async =>
      const MensagemPush(tipo: _tipoQualquer);
}

const _tipoQualquer = TipoNotificacao.teste;

void main() {
  test('sem permissão, nunca chama o register (que abriria o pedido)', () async {
    for (final permissao in [
      PermissaoPush.naoPerguntada,
      PermissaoPush.negada,
    ]) {
      final cliente = _ClienteFalso(permissaoAtual: permissao);
      final provedor = ProvedorTokenPushFirebase(cliente);

      expect(await provedor.obterToken(), isNull);
      expect(cliente.vezesRegistrado, 0);
      expect(cliente.vezesPedido, 0);
    }
  });

  test('com permissão, registra e devolve o FID', () async {
    final cliente = _ClienteFalso();
    final provedor = ProvedorTokenPushFirebase(cliente);

    expect(await provedor.obterToken(), 'fid-1');
    expect(cliente.vezesRegistrado, 1);
  });

  test('o FID fica guardado: não registra de novo a cada leitura', () async {
    final cliente = _ClienteFalso();
    final provedor = ProvedorTokenPushFirebase(cliente);

    await provedor.obterToken();
    await provedor.obterToken();

    expect(cliente.vezesRegistrado, 1);
  });

  test('pedidos simultâneos fazem um registro só', () async {
    final cliente = _ClienteFalso();
    final provedor = ProvedorTokenPushFirebase(cliente);

    final tokens = await Future.wait([
      provedor.obterToken(),
      provedor.obterToken(),
    ]);

    expect(tokens, ['fid-1', 'fid-1']);
    expect(cliente.vezesRegistrado, 1);
  });

  test('se o FID não chegar, desiste em vez de travar', () async {
    final provedor = ProvedorTokenPushFirebase(
      _ClienteFalso(fid: null),
      limiteDoRegistro: const Duration(milliseconds: 10),
    );

    expect(await provedor.obterToken(), isNull);
  });

  test('só a troca de FID conta como renovação', () async {
    final cliente = _ClienteFalso();
    final provedor = ProvedorTokenPushFirebase(cliente);
    final renovados = <String>[];
    provedor.aoRenovar.listen(renovados.add);

    await provedor.obterToken();
    await Future<void>.delayed(Duration.zero);
    expect(renovados, isEmpty);

    cliente.registros.add('fid-1'); // mesmo valor: nada a enviar
    cliente.registros.add('fid-2');
    await Future<void>.delayed(Duration.zero);

    expect(renovados, ['fid-2']);
    expect(await provedor.obterToken(), 'fid-2');
  });

  test('apagar invalida o FID: o próximo login registra de novo', () async {
    final cliente = _ClienteFalso();
    final provedor = ProvedorTokenPushFirebase(cliente);
    await provedor.obterToken();

    await provedor.apagar();
    await provedor.obterToken();

    expect(cliente.vezesDesregistrado, 1);
    expect(cliente.vezesRegistrado, 2);
  });

  test('sem Firebase, tudo fica indisponível e nada é chamado', () async {
    final cliente = _ClienteFalso(estaDisponivel: false);
    final provedor = ProvedorTokenPushFirebase(cliente);

    expect(await provedor.permissao(), PermissaoPush.indisponivel);
    expect(await provedor.pedirPermissao(), PermissaoPush.indisponivel);
    expect(await provedor.obterToken(), isNull);
    expect(await provedor.aberturaInicial(), isNull);
    await provedor.apagar();
    expect(await provedor.mensagens.toList(), isEmpty);

    expect(cliente.vezesRegistrado, 0);
    expect(cliente.vezesDesregistrado, 0);
    expect(cliente.vezesPedido, 0);
  });

  test('com Firebase, as mensagens chegam', () async {
    final provedor = ProvedorTokenPushFirebase(_ClienteFalso());

    expect(await provedor.mensagens.length, 1);
  });
}
