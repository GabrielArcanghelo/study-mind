import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'preferencia_tema.dart';

const chavePreferenciaTema = 'preferencia_tema';

/// Instância já carregada no `main()` (e nos testes), para que o tema salvo
/// esteja disponível de forma síncrona na primeira frame.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Sobrescreva no main() ou no teste.'),
);

/// Tema escolhido (Sistema, Claro ou Escuro), salvo localmente.
final temaProvider = NotifierProvider<TemaController, PreferenciaTema>(
  TemaController.new,
);

class TemaController extends Notifier<PreferenciaTema> {
  @override
  PreferenciaTema build() => PreferenciaTema.deTexto(
    ref.watch(sharedPreferencesProvider).getString(chavePreferenciaTema),
  );

  /// Troca na hora (o estado muda antes de gravar) e persiste em seguida.
  Future<void> escolher(PreferenciaTema preferencia) async {
    state = preferencia;
    await ref
        .read(sharedPreferencesProvider)
        .setString(chavePreferenciaTema, preferencia.name);
  }
}
