import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/aviso_inline.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/cabecalho_tela.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';
import '../../../../shared/widgets/largura_limitada.dart';
import '../../../auth/presentation/widgets/campo_senha.dart';
import '../../providers/perfil_provider.dart';

/// Troca de e-mail estando logado, em dois passos na mesma tela:
/// 1. novo e-mail + senha atual → o back-end envia um código ao e-mail novo;
/// 2. código de 6 dígitos → o e-mail é trocado.
///
/// Os outros aparelhos continuam conectados: o login identifica o aluno pelo
/// id, não pelo e-mail. A senha digitada fica só no campo (memória da tela),
/// para o "Reenviar código" não pedir de novo.
class AlterarEmailScreen extends ConsumerStatefulWidget {
  const AlterarEmailScreen({super.key});

  @override
  ConsumerState<AlterarEmailScreen> createState() => _AlterarEmailScreenState();
}

class _AlterarEmailScreenState extends ConsumerState<AlterarEmailScreen> {
  final _formularioPedido = GlobalKey<FormState>();
  final _formularioCodigo = GlobalKey<FormState>();
  final _novoEmail = TextEditingController();
  final _senhaAtual = TextEditingController();
  final _codigo = TextEditingController();

  /// Preenchido quando o código foi enviado: a tela passa ao segundo passo.
  String? _mensagemEnvio;

  @override
  void dispose() {
    _novoEmail.dispose();
    _senhaAtual.dispose();
    _codigo.dispose();
    super.dispose();
  }

  Future<bool> _pedirCodigo() {
    return ref
        .read(pedirCodigoEmailControllerProvider.notifier)
        .pedir(novoEmail: _novoEmail.text.trim(), senhaAtual: _senhaAtual.text);
  }

  Future<void> _enviarPedido() async {
    if (!_formularioPedido.currentState!.validate()) return;
    final enviado = await _pedirCodigo();
    if (!enviado || !mounted) return;
    setState(
      () => _mensagemEnvio =
          'Enviamos um código de 6 dígitos para ${_novoEmail.text.trim()}. '
          'Ele vale por 15 minutos.',
    );
  }

  Future<void> _reenviar() async {
    final mensageiro = ScaffoldMessenger.of(context);
    final enviado = await _pedirCodigo();
    if (!mounted) return;
    // Pedido com menos de 1 minuto volta como erro (429) com a mensagem do
    // back-end, que diz para aguardar.
    final erro = ref.read(pedirCodigoEmailControllerProvider).error;
    mensageiro.showSnackBar(
      SnackBar(
        content: Text(
          enviado
              ? 'Código reenviado. Confira seu e-mail e a caixa de spam.'
              : ApiException.mensagemDe(erro!),
        ),
      ),
    );
  }

  void _voltarAoPedido() {
    _codigo.clear();
    ref.invalidate(confirmarEmailControllerProvider);
    setState(() => _mensagemEnvio = null);
  }

  Future<void> _confirmar() async {
    if (!_formularioCodigo.currentState!.validate()) return;
    final trocou = await ref
        .read(confirmarEmailControllerProvider.notifier)
        .confirmar(_codigo.text.trim());
    if (!trocou || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('E-mail alterado. Use o novo para entrar.')),
    );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Rotas.perfil);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CabecalhoTela(titulo: 'Alterar e-mail'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: LarguraLimitada(
            child: _mensagemEnvio == null
                ? _passoPedido(context)
                : _passoCodigo(context, _mensagemEnvio!),
          ),
        ),
      ),
    );
  }

  Widget _passoPedido(BuildContext context) {
    final envio = ref.watch(pedirCodigoEmailControllerProvider);
    return Form(
      key: _formularioPedido,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AvisoInline(
              tipo: TipoAviso.info,
              icone: AppIcones.info,
              mensagem:
                  'Vamos enviar um código para o novo e-mail. A troca só vale '
                  'depois que você digitar esse código.',
            ),
            const SizedBox(height: 24),
            CampoComRotulo(
              rotulo: 'Novo e-mail',
              child: TextFormField(
                controller: _novoEmail,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: Validadores.email,
              ),
            ),
            const SizedBox(height: 16),
            CampoSenha(
              controller: _senhaAtual,
              rotulo: 'Senha atual',
              validator: Validadores.senhaAtual,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              aoConfirmar: _enviarPedido,
            ),
            const SizedBox(height: 24),
            // 403 (senha), 409 (e-mail em uso) e 429 (aguarde) aparecem aqui,
            // sem limpar os campos e sem deslogar.
            if (envio.hasError) ...[
              AvisoErro(mensagem: ApiException.mensagemDe(envio.error!)),
              const SizedBox(height: 16),
            ],
            BotaoPrincipal(
              texto: 'Enviar código',
              carregando: envio.isLoading,
              aoPressionar: _enviarPedido,
            ),
          ],
        ),
      ),
    );
  }

  Widget _passoCodigo(BuildContext context, String mensagem) {
    final envio = ref.watch(confirmarEmailControllerProvider);
    final reenviando = ref.watch(pedirCodigoEmailControllerProvider).isLoading;
    final c = context.coresSM;
    return Form(
      key: _formularioCodigo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AvisoInline(
            tipo: TipoAviso.info,
            icone: AppIcones.email,
            mensagem: mensagem,
          ),
          const SizedBox(height: 24),
          CampoComRotulo(
            rotulo: 'Código',
            child: TextFormField(
              controller: _codigo,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(
                  Validadores.tamanhoCodigoRedefinicao,
                ),
              ],
              textInputAction: TextInputAction.done,
              validator: Validadores.codigoRedefinicao,
              onFieldSubmitted: (_) => _confirmar(),
              // Mesmo estilo do código da redefinição de senha.
              style: TextStyle(
                fontFamily: AppFontes.titulos,
                fontWeight: FontWeight.w700,
                fontSize: 22,
                letterSpacing: 10,
                color: c.tinta,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          // Wrap: em telas estreitas os links quebram de linha.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: envio.isLoading || reenviando ? null : _reenviar,
                child: Text(reenviando ? 'Enviando...' : 'Reenviar código'),
              ),
              TextButton(
                onPressed: envio.isLoading ? null : _voltarAoPedido,
                child: const Text('Trocar e-mail'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (envio.hasError) ...[
            AvisoErro(mensagem: ApiException.mensagemDe(envio.error!)),
            const SizedBox(height: 16),
          ],
          BotaoPrincipal(
            texto: 'Confirmar novo e-mail',
            carregando: envio.isLoading,
            aoPressionar: _confirmar,
          ),
        ],
      ),
    );
  }
}
