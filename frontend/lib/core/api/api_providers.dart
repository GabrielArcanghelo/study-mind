import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../armazenamento/token_storage.dart';
import '../config/ambiente.dart';
import 'api_client.dart';
import 'auth_interceptor.dart';
import 'eventos_sessao.dart';

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => TokenStorage(const FlutterSecureStorage()),
);

final eventosSessaoProvider = Provider<EventosSessao>((ref) {
  final eventos = EventosSessao();
  ref.onDispose(eventos.fechar);
  return eventos;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final opcoes = ApiClient.opcoesBase(Ambiente.apiUrl);
  final dioSemAuth = Dio(opcoes);
  final dio = Dio(opcoes)
    ..interceptors.add(
      AuthInterceptor(
        storage: ref.watch(tokenStorageProvider),
        dioSemAuth: dioSemAuth,
        aoEncerrarSessao: ref.watch(eventosSessaoProvider).notificarExpiracao,
      ),
    );

  ref.onDispose(() {
    dio.close();
    dioSemAuth.close();
  });
  return ApiClient(dio);
});
