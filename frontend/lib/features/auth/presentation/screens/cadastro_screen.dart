import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/largura_limitada.dart';
import '../../providers/formularios_auth_provider.dart';
import '../widgets/cabecalho_auth.dart';
import '../widgets/campo_senha.dart';

class CadastroScreen extends ConsumerStatefulWidget {
  const CadastroScreen({super.key});

  @override
  ConsumerState<CadastroScreen> createState() => _CadastroScreenState();
}

class _CadastroScreenState extends ConsumerState<CadastroScreen> {
  final _formulario = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _senha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  void _cadastrar() {
    if (!_formulario.currentState!.validate()) return;
    ref
        .read(cadastroControllerProvider.notifier)
        .cadastrar(
          nome: _nome.text.trim(),
          email: _email.text.trim(),
          senha: _senha.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final envio = ref.watch(cadastroControllerProvider);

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
                    const CabecalhoAuth(subtitulo: 'Crie sua conta'),
                    const SizedBox(height: 32),
                    TextFormField(
                      controller: _nome,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      textInputAction: TextInputAction.next,
                      validator: Validadores.nome,
                      decoration: const InputDecoration(
                        labelText: 'Nome',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 16),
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
                      validator: Validadores.senhaNova,
                      autofillHints: const [AutofillHints.newPassword],
                    ),
                    const SizedBox(height: 16),
                    CampoSenha(
                      controller: _confirmacao,
                      rotulo: 'Confirmar senha',
                      validator: Validadores.confirmacaoSenha(
                        () => _senha.text,
                      ),
                      autofillHints: const [AutofillHints.newPassword],
                      textInputAction: TextInputAction.done,
                      aoConfirmar: _cadastrar,
                    ),
                    const SizedBox(height: 24),
                    if (envio.hasError) ...[
                      AvisoErro(
                        mensagem: ApiException.mensagemDe(envio.error!),
                      ),
                      const SizedBox(height: 16),
                    ],
                    BotaoPrincipal(
                      texto: 'Criar conta',
                      carregando: envio.isLoading,
                      aoPressionar: _cadastrar,
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: envio.isLoading
                          ? null
                          : () => context.go(Rotas.login),
                      child: const Text('Já tem conta? Entrar'),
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
