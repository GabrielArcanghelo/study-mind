import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/botao_icone.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';
import '../../../../shared/widgets/icone_em_quadrado.dart';
import '../../../../shared/widgets/largura_limitada.dart';
import '../../providers/formularios_auth_provider.dart';
import '../widgets/cabecalho_auth.dart';

/// Primeiro passo da recuperação: pedir o código de 6 dígitos por e-mail.
class EsqueciSenhaScreen extends ConsumerStatefulWidget {
  const EsqueciSenhaScreen({super.key, this.emailInicial});

  /// E-mail já digitado no login, para o aluno não precisar redigitar.
  final String? emailInicial;

  @override
  ConsumerState<EsqueciSenhaScreen> createState() => _EsqueciSenhaScreenState();
}

class _EsqueciSenhaScreenState extends ConsumerState<EsqueciSenhaScreen> {
  final _formulario = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.emailInicial);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_formulario.currentState!.validate()) return;
    final email = _email.text.trim();
    final enviado = await ref
        .read(solicitarCodigoControllerProvider.notifier)
        .solicitar(email);
    if (enviado && mounted) context.go(Rotas.redefinirSenhaPara(email));
  }

  @override
  Widget build(BuildContext context) {
    final envio = ref.watch(solicitarCodigoControllerProvider);
    void voltar() => context.go(Rotas.login);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: LarguraLimitada(
            child: Form(
              key: _formulario,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: BotaoIcone(
                      icone: AppIcones.voltar,
                      dica: 'Voltar para o login',
                      aoPressionar: envio.isLoading ? null : voltar,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const CabecalhoAuth(
                    titulo: 'Recuperar a senha',
                    subtitulo:
                        'Informe o e-mail da sua conta. Vamos enviar um código '
                        'de 6 dígitos para você criar uma nova senha.',
                    topo: IconeEmQuadrado(icone: AppIcones.email, tamanho: 64),
                  ),
                  const SizedBox(height: 28),
                  CampoComRotulo(
                    rotulo: 'E-mail',
                    child: TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _enviar(),
                      validator: Validadores.email,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (envio.hasError) ...[
                    AvisoErro(mensagem: ApiException.mensagemDe(envio.error!)),
                    const SizedBox(height: 16),
                  ],
                  BotaoPrincipal(
                    texto: 'Enviar código',
                    carregando: envio.isLoading,
                    aoPressionar: _enviar,
                  ),
                  const SizedBox(height: 32),
                  Center(
                    child: TextButton(
                      onPressed: envio.isLoading ? null : voltar,
                      child: const Text('Voltar para o login'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
