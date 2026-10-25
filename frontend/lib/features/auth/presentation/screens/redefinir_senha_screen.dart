import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/largura_limitada.dart';
import '../../providers/formularios_auth_provider.dart';
import '../widgets/botao_reenviar_codigo.dart';
import '../widgets/cabecalho_auth.dart';
import '../widgets/campo_senha.dart';

/// Segundo passo da recuperação: código recebido por e-mail + nova senha.
class RedefinirSenhaScreen extends ConsumerStatefulWidget {
  const RedefinirSenhaScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<RedefinirSenhaScreen> createState() =>
      _RedefinirSenhaScreenState();
}

class _RedefinirSenhaScreenState extends ConsumerState<RedefinirSenhaScreen> {
  final _formulario = GlobalKey<FormState>();
  final _codigo = TextEditingController();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();

  @override
  void dispose() {
    _codigo.dispose();
    _senha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  Future<void> _redefinir() async {
    if (!_formulario.currentState!.validate()) return;
    final redefinida = await ref
        .read(redefinirSenhaControllerProvider.notifier)
        .redefinir(
          email: widget.email,
          codigo: _codigo.text.trim(),
          novaSenha: _senha.text,
        );
    if (redefinida && mounted) context.go(Rotas.loginSenhaRedefinida);
  }

  @override
  Widget build(BuildContext context) {
    final envio = ref.watch(redefinirSenhaControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: LarguraLimitada(
            child: Form(
              key: _formulario,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 32),
                    const CabecalhoAuth(subtitulo: 'Criar nova senha'),
                    const SizedBox(height: 24),
                    Text(
                      'Se houver uma conta com ${widget.email}, enviamos um '
                      'código de 6 dígitos. Ele vale por 15 minutos.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _codigo,
                      keyboardType: TextInputType.number,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(
                          Validadores.tamanhoCodigoRedefinicao,
                        ),
                      ],
                      textInputAction: TextInputAction.next,
                      validator: Validadores.codigoRedefinicao,
                      decoration: const InputDecoration(
                        labelText: 'Código',
                        prefixIcon: Icon(Icons.pin_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    CampoSenha(
                      controller: _senha,
                      rotulo: 'Nova senha',
                      validator: Validadores.senhaNova,
                      autofillHints: const [AutofillHints.newPassword],
                    ),
                    const SizedBox(height: 16),
                    CampoSenha(
                      controller: _confirmacao,
                      rotulo: 'Confirmar nova senha',
                      validator: Validadores.confirmacaoSenha(
                        () => _senha.text,
                      ),
                      autofillHints: const [AutofillHints.newPassword],
                      textInputAction: TextInputAction.done,
                      aoConfirmar: _redefinir,
                    ),
                    const SizedBox(height: 24),
                    if (envio.hasError) ...[
                      AvisoErro(
                        mensagem: ApiException.mensagemDe(envio.error!),
                      ),
                      const SizedBox(height: 16),
                    ],
                    BotaoPrincipal(
                      texto: 'Redefinir senha',
                      carregando: envio.isLoading,
                      aoPressionar: _redefinir,
                    ),
                    const SizedBox(height: 8),
                    BotaoReenviarCodigo(email: widget.email),
                    TextButton(
                      onPressed: envio.isLoading
                          ? null
                          : () =>
                                context.go(Rotas.esqueciSenhaCom(widget.email)),
                      child: const Text('Trocar e-mail'),
                    ),
                    TextButton(
                      onPressed: envio.isLoading
                          ? null
                          : () => context.go(Rotas.login),
                      child: const Text('Voltar para o login'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
