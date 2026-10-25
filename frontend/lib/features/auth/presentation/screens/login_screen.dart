import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/aviso_sucesso.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';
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
      body: SingleChildScrollView(
        child: LarguraLimitada(
          larguraMaxima: 480,
          child: Form(
            key: _formulario,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CabecalhoAuthAzul(
                    titulo: 'Estude com foco.\nLembre de verdade.',
                    subtitulo: 'Entre para continuar sua sequência de estudos.',
                  ),
                  // O cartão sobe 36 px por cima do topo azul.
                  Transform.translate(
                    offset: const Offset(0, -36),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: CartaoFormularioAuth(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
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
                                        Rotas.esqueciSenhaCom(
                                          _email.text.trim(),
                                        ),
                                      ),
                                child: const Text('Esqueci minha senha'),
                              ),
                            ),
                            const SizedBox(height: 4),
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
                          ],
                        ),
                      ),
                    ),
                  ),
                  const _DestaquesDoApp(),
                  const SizedBox(height: 12),
                  LinkAuth(
                    pergunta: 'Não tem conta? ',
                    acao: 'Cadastre-se',
                    aoTocar: envio.isLoading
                        ? null
                        : () => context.go(Rotas.cadastro),
                  ),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dois recursos do app no rodapé do login.
class _DestaquesDoApp extends StatelessWidget {
  const _DestaquesDoApp();

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final estilo = Theme.of(context).textTheme.bodySmall?.copyWith(
      fontWeight: FontWeight.w500,
    );
    Widget destaque(IconData icone, Color cor, String texto) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 16, color: cor),
        const SizedBox(width: 6),
        Text(texto, style: estilo),
      ],
    );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 20,
      runSpacing: 8,
      children: [
        destaque(AppIcones.flashcards, c.ia, 'Flashcards com IA'),
        destaque(AppIcones.dominio, c.sucessoTexto, 'Domínio por matéria'),
      ],
    );
  }
}
