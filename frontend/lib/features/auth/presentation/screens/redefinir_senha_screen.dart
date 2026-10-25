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
import '../../../../shared/widgets/botao_icone.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';
import '../../../../shared/widgets/largura_limitada.dart';
import '../../providers/formularios_auth_provider.dart';
import '../widgets/botao_reenviar_codigo.dart';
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
    final tema = Theme.of(context);
    final c = context.coresSM;
    void trocarEmail() => context.go(Rotas.esqueciSenhaCom(widget.email));
    final corpo = tema.textTheme.bodyLarge?.copyWith(
      color: c.texto2,
      height: 1.5,
    );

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
                    Align(
                      alignment: Alignment.centerLeft,
                      child: BotaoIcone(
                        icone: AppIcones.voltar,
                        dica: 'Trocar e-mail',
                        aoPressionar: envio.isLoading ? null : trocarEmail,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Semantics(
                      header: true,
                      child: Text(
                        'Criar nova senha',
                        style: tema.textTheme.headlineMedium?.copyWith(
                          fontSize: 28,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text.rich(
                      TextSpan(
                        text: 'Se houver uma conta com ',
                        children: [
                          TextSpan(
                            text: widget.email,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: c.tinta,
                            ),
                          ),
                          const TextSpan(
                            text:
                                ', enviamos um código de 6 dígitos. Ele vale '
                                'por 15 minutos.',
                          ),
                        ],
                      ),
                      style: corpo,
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
                        textInputAction: TextInputAction.next,
                        validator: Validadores.codigoRedefinicao,
                        // Dígitos grandes e espaçados, como as caixinhas do
                        // design, mas num campo só.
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
                    Align(
                      alignment: Alignment.centerLeft,
                      child: BotaoReenviarCodigo(email: widget.email),
                    ),
                    const SizedBox(height: 8),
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
                    const SizedBox(height: 32),
                    // Wrap: em telas estreitas (ou fonte grande) os links
                    // quebram de linha em vez de estourar a largura.
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: envio.isLoading ? null : trocarEmail,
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
