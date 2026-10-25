import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../../perfil/presentation/widgets/botao_perfil.dart';
import '../../data/models/mensagem_chat.dart';
import '../../providers/chat_provider.dart';
import '../widgets/aviso_limite_diario.dart';
import '../widgets/bolha_mensagem.dart';
import '../widgets/campo_mensagem.dart';
import '../widgets/chips_sugestao.dart';
import '../widgets/dialogo_nova_conversa.dart';
import '../widgets/erro_envio.dart';
import '../widgets/indicador_digitando.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/botao_icone.dart';
import '../../../../shared/widgets/icone_em_quadrado.dart';
import '../../../sessoes/providers/sessoes_provider.dart';

/// Aba Chat: conversa com a IA, com o histórico vindo do back-end.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _campo = TextEditingController();

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  /// Limpa o campo e envia. Se falhar (429, 502...), o texto volta ao campo:
  /// o que o aluno digitou nunca se perde.
  Future<void> _enviar(String texto) async {
    _campo.clear();
    final enviou = await ref.read(chatProvider.notifier).enviar(texto);
    if (!enviou && mounted && _campo.text.isEmpty) {
      _campo.text = texto;
      _campo.selection = TextSelection.collapsed(offset: texto.length);
    }
  }

  Future<void> _novaConversa() async {
    final escolha = await escolherNovaConversa(context);
    if (escolha == null || !mounted) return;

    final erro = await ref
        .read(chatProvider.notifier)
        .novaConversa(idAssunto: escolha.idAssunto);
    if (erro != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(ApiException.mensagemDe(erro))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(chatProvider);
    final enviando = estado.value?.enviando ?? false;

    return Scaffold(
      appBar: _CabecalhoChat(
        idAssunto: estado.value?.conversa?.idAssunto,
        aoNovaConversa: estado.hasValue && !enviando ? _novaConversa : null,
      ),
      body: estado.when(
        loading: () => const Carregando(mensagem: 'Carregando conversa…'),
        error: (erro, _) => MensagemErro(
          mensagem: ApiException.mensagemDe(erro),
          aoTentarNovamente: () => ref.invalidate(chatProvider),
        ),
        data: (chat) => _Conversa(
          chat: chat,
          campo: _campo,
          aoEnviar: () => _enviar(_campo.text),
          aoSugerir: _enviar,
          aoTentarNovamente: () {
            final texto = chat.ultimoTexto;
            if (texto != null) _enviar(texto);
          },
        ),
      ),
    );
  }
}

class _Conversa extends ConsumerWidget {
  const _Conversa({
    required this.chat,
    required this.campo,
    required this.aoEnviar,
    required this.aoSugerir,
    required this.aoTentarNovamente,
  });

  final EstadoChat chat;
  final TextEditingController campo;
  final VoidCallback aoEnviar;
  final ValueChanged<String> aoSugerir;
  final VoidCallback aoTentarNovamente;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agora = ref.read(relogioChatProvider)();
    final bloqueado = chat.limiteAtingido(agora);
    final vazio =
        chat.mensagens.isEmpty && !chat.enviando && chat.erroEnvio == null;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            Expanded(
              child: vazio
                  ? _Vazio(
                      ligadaAAssunto: chat.conversa?.ligadaAAssunto ?? false,
                    )
                  : _Mensagens(
                      chat: chat,
                      aoTentarNovamente: aoTentarNovamente,
                    ),
            ),
            if (bloqueado && chat.avisoLimite != null)
              AvisoLimiteDiario(mensagem: chat.avisoLimite!),
            ChipsSugestao(
              controller: campo,
              habilitado: !chat.enviando && !bloqueado,
              aoEscolher: aoSugerir,
            ),
            CampoMensagem(
              controller: campo,
              habilitado: !chat.enviando && !bloqueado,
              aoEnviar: aoEnviar,
            ),
          ],
        ),
      ),
    );
  }
}

class _Vazio extends StatelessWidget {
  const _Vazio({required this.ligadaAAssunto});

  final bool ligadaAAssunto;

  @override
  Widget build(BuildContext context) {
    return EstadoVazio(
      icone: AppIcones.assistente,
      tom: TomFuncao.ia,
      titulo: 'Tire dúvidas com a IA',
      mensagem: ligadaAAssunto
          ? 'Os questionários gerados nesta conversa ficam salvos no '
                'assunto escolhido.'
          : 'Peça resumos, questões e flashcards. Para salvar os '
                'questionários, inicie uma nova conversa ligada a um assunto.',
    );
  }
}

class _Mensagens extends StatelessWidget {
  const _Mensagens({required this.chat, required this.aoTentarNovamente});

  final EstadoChat chat;
  final VoidCallback aoTentarNovamente;

  @override
  Widget build(BuildContext context) {
    final itens = <Widget>[
      for (final mensagem in chat.mensagens)
        _bolha(context, mensagem, chat.flashcardsPorMensagem[mensagem.id] ?? 0),
      if (chat.textoEnviando != null) ...[
        // Bolha otimista: aparece na hora, antes da resposta da IA.
        BolhaMensagem(
          mensagem: MensagemChat(
            id: 0,
            papel: PapelMensagem.usuario,
            conteudo: chat.textoEnviando!,
            criadoEm: DateTime.now().toUtc(),
          ),
        ),
        const IndicadorDigitando(),
      ],
      if (chat.erroEnvio != null)
        ErroEnvio(erro: chat.erroEnvio!, aoTentarNovamente: aoTentarNovamente),
    ];

    // Lista invertida: o fim da conversa fica ancorado embaixo, e novas
    // mensagens aparecem sem precisar rolar.
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      itemCount: itens.length,
      itemBuilder: (context, indice) => itens[itens.length - 1 - indice],
    );
  }

  Widget _bolha(BuildContext context, MensagemChat mensagem, int flashcards) {
    return BolhaMensagem(
      mensagem: mensagem,
      flashcardsCriados: flashcards,
      // Rota dentro da aba Chat: o botão "voltar" retorna à conversa.
      aoAbrirQuestionario: (id) => context.push(Rotas.questionarioDoChat(id)),
      aoRevisarFlashcards: () => context.go(Rotas.revisao()),
    );
  }
}

/// Topo do chat: selo violeta do assistente, título e, se a conversa
/// estiver ligada a um assunto, "Matéria › Assunto". À direita, "nova
/// conversa" (e o perfil, no celular).
class _CabecalhoChat extends ConsumerWidget implements PreferredSizeWidget {
  const _CabecalhoChat({required this.idAssunto, required this.aoNovaConversa});

  final int? idAssunto;
  final VoidCallback? aoNovaConversa;

  @override
  Size get preferredSize => const Size.fromHeight(76);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.coresSM;
    final tema = Theme.of(context);
    final id = idAssunto;
    // Só para mostrar o assunto; se o catálogo falhar, o topo fica sem ele.
    final assunto = id == null
        ? null
        : ref.watch(catalogoAssuntosProvider).value?.assunto(id);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.superficie,
        border: Border(bottom: BorderSide(color: c.borda)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 14, 12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: c.ia,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(AppIcones.assistente, color: c.noIa, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Assistente de estudos',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.titleLarge?.copyWith(fontSize: 17),
                    ),
                    if (assunto != null)
                      Text(
                        '${assunto.materiaNome} › ${assunto.assuntoNome}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              BotaoIcone(
                icone: AppIcones.adicionar,
                dica: 'Nova conversa',
                aoPressionar: aoNovaConversa,
              ),
              if (MediaQuery.sizeOf(context).width < 600) const BotaoPerfil(),
            ],
          ),
        ),
      ),
    );
  }
}
