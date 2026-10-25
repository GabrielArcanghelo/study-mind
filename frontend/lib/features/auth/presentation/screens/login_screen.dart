import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/aviso_sucesso.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/largura_limitada.dart';
import '../../providers/auth_provider.dart';
import '../../providers/formularios_auth_provider.dart';
import '../widgets/cabecalho_auth.dart';
import '../widgets/campo_senha.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.senhaRedefinida = false});

  /// Veio da tela de redefinição: mostra o aviso de sucesso.
  final bool senhaRedefinida;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formulario = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _senha = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  void _entrar() {
    if (!_formulario.currentState!.validate()) return;
    ref
        .read(loginControllerProvider.notifier)
        .entrar(email: _email.text.trim(), senha: _senha.text);
  }

  @override
  Widget build(BuildContext context) {
    final envio = ref.watch(loginControllerProvider);
    final estadoAuth = ref.watch(authProvider);
    final naoAutenticado = estadoAuth is AuthNaoAutenticado ? estadoAuth : null;

    // O erro do envio tem prioridade. Depois de redefinir a senha, o motivo
    // da sessão anterior (ex.: "Sua senha foi alterada") já não interessa.
    final mensagemErro = envio.hasError
        ? ApiException.mensagemDe(envio.error!)
        : (widget.senhaRedefinida ? null : naoAutenticado?.motivo);
    final mensagemSucesso = envio.hasError
        ? null
        : (widget.senhaRedefinida
              ? 'Senha redefinida! Entre com a nova senha.'
              : naoAutenticado?.aviso);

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
                    const CabecalhoAuth(
                      subtitulo: 'Entre para continuar estudando',
                    ),
                    const SizedBox(height: 32),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      validator: Validadores.email,
                      decoration: const InputDecoration(
                        labelText: 'E-mail',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    CampoSenha(
                      controller: _senha,
                      rotulo: 'Senha',
                      validator: Validadores.senhaLogin,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      aoConfirmar: _entrar,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: envio.isLoading
                            ? null
                            : () => context.go(
                                Rotas.esqueciSenhaCom(_email.text.trim()),
                              ),
                        child: const Text('Esqueci minha senha'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (mensagemSucesso != null) ...[
                      AvisoSucesso(mensagem: mensagemSucesso),
                      const SizedBox(height: 16),
                    ],
                    if (mensagemErro != null) ...[
                      AvisoErro(mensagem: mensagemErro),
                      const SizedBox(height: 16),
                    ],
                    BotaoPrincipal(
                      texto: 'Entrar',
                      carregando: envio.isLoading,
                      aoPressionar: _entrar,
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: envio.isLoading
                          ? null
                          : () => context.go(Rotas.cadastro),
                      child: const Text('Não tem conta? Cadastre-se'),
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
