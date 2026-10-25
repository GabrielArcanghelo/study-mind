import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';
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
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: LarguraLimitada(
            child: Form(
              key: _formulario,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    const CabecalhoAuth(
                      titulo: 'Crie sua conta',
                      subtitulo:
                          'Organize matérias, revise com IA e acompanhe seu domínio.',
                    ),
                    const SizedBox(height: 28),
                    CartaoFormularioAuth(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          CampoComRotulo(
                            rotulo: 'Nome',
                            child: TextFormField(
                              controller: _nome,
                              textCapitalization: TextCapitalization.words,
                              autofillHints: const [AutofillHints.name],
                              textInputAction: TextInputAction.next,
                              validator: Validadores.nome,
                            ),
                          ),
                          const SizedBox(height: 16),
                          CampoComRotulo(
                            rotulo: 'E-mail',
                            child: TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              textInputAction: TextInputAction.next,
                              validator: Validadores.email,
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
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    LinkAuth(
                      pergunta: 'Já tem conta? ',
                      acao: 'Entrar',
                      aoTocar: envio.isLoading
                          ? null
                          : () => context.go(Rotas.login),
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
