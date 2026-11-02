// Service worker do push no web. O nome e o local são exigência do FCM.
//
// O clique precisa ser registrado ANTES dos importScripts: se vier depois, o
// SDK do Firebase pode sobrescrever o comportamento.
self.addEventListener('notificationclick', (evento) => {
  evento.notification.close();
  evento.waitUntil(abrirApp(evento.notification.data || {}));
});

// A versão precisa ser a mesma que o firebase_core_web usa na página
// (supportedFirebaseJsSdkVersion). Confira ao atualizar o pacote.
importScripts('https://www.gstatic.com/firebasejs/13.1.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/13.1.0/firebase-messaging-compat.js');
importScripts('firebase-config.js');

firebase.initializeApp(self.STUDY_MIND_FIREBASE.config);

// O back-end manda mensagem só de dados no web, então quem exibe é este código.
// Com uma aba visível o SDK entrega a mensagem à página, e este trecho não roda.
firebase.messaging().onBackgroundMessage((mensagem) => {
  const dados = mensagem.data || {};
  return self.registration.showNotification(dados.titulo || 'Study Mind', {
    body: dados.corpo || '',
    icon: 'icons/Icon-192.png',
    tag: `notificacao-${dados.id_notificacao}`,
    data: dados,
  });
});

// Aba já aberta: foca e avisa a página. Nenhuma aberta: abre pela Splash, que
// continua até o destino depois de confirmar a sessão. Só viajam o tipo e o id;
// quem escolhe a tela é o Dart (destinoDaNotificacao).
async function abrirApp(dados) {
  const base = new URL('./', self.location).href;
  // includeUncontrolled: o escopo deste service worker não é o da página.
  const abas = await clients.matchAll({ type: 'window', includeUncontrolled: true });
  const aba = abas.find((cliente) => cliente.url.startsWith(base));

  if (aba) {
    await aba.focus();
    aba.postMessage({
      origem: 'study_mind_push',
      tipo: dados.tipo,
      id_sessao: dados.id_sessao,
    });
    return;
  }

  const parametros = new URLSearchParams({ tipo: dados.tipo || '' });
  if (dados.id_sessao) parametros.set('id_sessao', dados.id_sessao);
  await clients.openWindow(`${base}#/splash?${parametros}`);
}
