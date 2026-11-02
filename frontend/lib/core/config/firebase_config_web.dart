import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Lê o objeto que `web/firebase-config.js` coloca em `window`.
Map<Object?, Object?>? lerDadosFirebaseDoNavegador() {
  final dados = globalContext['STUDY_MIND_FIREBASE']?.dartify();
  return dados is Map<Object?, Object?> ? dados : null;
}
