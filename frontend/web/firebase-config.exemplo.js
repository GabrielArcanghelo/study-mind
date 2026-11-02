// Modelo da configuração do Firebase no web. Copie para firebase-config.js
// (fora do Git) e preencha com os dados do Console do Firebase:
// - config: Configurações do projeto → Geral → Seus apps → app Web;
// - vapidKey: Configurações do projeto → Cloud Messaging → Certificados push da Web.
//
// `self` existe tanto na página quanto no service worker, e os dois leem daqui.
self.STUDY_MIND_FIREBASE = {
  config: {
    apiKey: '',
    authDomain: '',
    projectId: '',
    storageBucket: '',
    messagingSenderId: '',
    appId: '',
    measurementId: '',
  },
  vapidKey: '',
};
