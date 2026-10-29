import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Todos os ícones do app, num único estilo (Lucide: traço, cantos
/// arredondados), conforme a seção 5 do `design/DESIGN.md`.
///
/// As telas usam só `AppIcones.xxx`, nunca `Icons.` ou `LucideIcons.` direto.
/// Trocar a biblioteca de ícones no futuro mexe apenas neste arquivo.
abstract final class AppIcones {
  // Navegação
  static const IconData inicio = LucideIcons.house;
  static const IconData estudar = LucideIcons.bookOpen;
  static const IconData agenda = LucideIcons.calendar;
  static const IconData assistente = LucideIcons.sparkles;

  // Recursos de estudo
  static const IconData ia = LucideIcons.sparkles;
  static const IconData flashcards = LucideIcons.layers;
  static const IconData questionario = LucideIcons.listChecks;
  static const IconData anotacoes = LucideIcons.fileText;
  static const IconData materia = LucideIcons.bookOpen;
  static const IconData assunto = LucideIcons.bookmark;
  static const IconData dominio = LucideIcons.chartLine;
  static const IconData dominioCaindo = LucideIcons.trendingDown;
  static const IconData desempenho = LucideIcons.chartColumn;
  static const IconData virarCartao = LucideIcons.repeat;
  static const IconData revisar = LucideIcons.rotateCcw;
  static const IconData importarPdf = LucideIcons.fileUp;

  // Motivação e progresso
  static const IconData sequencia = LucideIcons.flame;
  static const IconData metas = LucideIcons.target;
  static const IconData conquista = LucideIcons.partyPopper;
  static const IconData trofeu = LucideIcons.trophy;

  // Sessões e tempo
  static const IconData timer = LucideIcons.timer;
  static const IconData timerEsgotado = LucideIcons.timerOff;
  static const IconData relogio = LucideIcons.clock;
  static const IconData ampulheta = LucideIcons.hourglass;
  static const IconData estudarAgora = LucideIcons.circlePlay;
  static const IconData iniciar = LucideIcons.play;
  static const IconData concluir = LucideIcons.flag;
  static const IconData historico = LucideIcons.history;
  static const IconData data = LucideIcons.calendar;
  static const IconData periodo = LucideIcons.calendarRange;
  static const IconData hoje = LucideIcons.calendarCheck;
  static const IconData sessaoPerdida = LucideIcons.calendarX;
  static const IconData sessaoConcluida = LucideIcons.calendarCheck2;
  static const IconData alarme = LucideIcons.alarmClock;

  // Conta e sistema
  static const IconData notificacoes = LucideIcons.bell;
  static const IconData notificacaoAtiva = LucideIcons.bellRing;
  static const IconData perfil = LucideIcons.user;
  static const IconData perfilCirculo = LucideIcons.circleUser;
  static const IconData email = LucideIcons.mail;
  static const IconData senha = LucideIcons.lock;
  static const IconData redefinirSenha = LucideIcons.keyRound;
  static const IconData codigo = LucideIcons.hash;
  static const IconData sair = LucideIcons.logOut;
  static const IconData temaSistema = LucideIcons.monitorSmartphone;
  static const IconData temaClaro = LucideIcons.sun;
  static const IconData temaEscuro = LucideIcons.moon;
  static const IconData excluirConta = LucideIcons.userX;
  static const IconData mostrarSenha = LucideIcons.eye;
  static const IconData ocultarSenha = LucideIcons.eyeOff;
  static const IconData semConexao = LucideIcons.cloudOff;
  static const IconData bloqueado = LucideIcons.ban;

  // Chat
  static const IconData enviar = LucideIcons.send;
  static const IconData conversa = LucideIcons.messageSquare;
  static const IconData novaConversa = LucideIcons.messageSquarePlus;

  // Ações
  static const IconData adicionar = LucideIcons.plus;
  static const IconData remover = LucideIcons.minus;
  static const IconData editar = LucideIcons.pencil;
  static const IconData excluir = LucideIcons.trash2;
  static const IconData atualizar = LucideIcons.refreshCw;
  static const IconData filtros = LucideIcons.listFilter;
  static const IconData limparFiltros = LucideIcons.funnelX;
  static const IconData limparTudo = LucideIcons.listX;
  static const IconData buscaVazia = LucideIcons.searchX;
  static const IconData voltar = LucideIcons.chevronLeft;
  static const IconData fechar = LucideIcons.x;
  static const IconData avancar = LucideIcons.chevronRight;
  static const IconData seta = LucideIcons.arrowRight;
  static const IconData expandir = LucideIcons.chevronDown;
  static const IconData confirmar = LucideIcons.check;
  static const IconData maisAcoes = LucideIcons.ellipsisVertical;

  // Estados
  static const IconData sucesso = LucideIcons.circleCheck;
  static const IconData erro = LucideIcons.circleAlert;
  static const IconData alerta = LucideIcons.triangleAlert;
  static const IconData info = LucideIcons.info;
  static const IconData errado = LucideIcons.circleX;
  static const IconData emBranco = LucideIcons.circleMinus;
  static const IconData naoMarcado = LucideIcons.circle;
  static const IconData marcado = LucideIcons.circleDot;
  static const IconData caixaMarcada = LucideIcons.squareCheckBig;
  static const IconData caixaVazia = LucideIcons.square;
  static const IconData ponto = LucideIcons.dot;
}
