import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/largura_limitada.dart';
import '../../../auth/presentation/widgets/campo_senha.dart';
import '../../providers/perfil_provider.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../shared/widgets/aviso_inline.dart';
import '../../../../shared/widgets/cabecalho_tela.dart';

/// Troca de senha estando logado: senha atual + nova + confirmação, com a
/// mesma regra do cadastro. Este aparelho continua logado (recebe tokens
/// novos); os outros são desconectados pelo back-end.
class AlterarSenhaScreen extends ConsumerStatefulWidget {
  const AlterarSenhaScreen({super.key});

  @override
  ConsumerState<AlterarSenhaScreen> createState() => _AlterarSenhaScreenState();
}

class _AlterarSenhaScreenState extends ConsumerState<AlterarSenhaScreen> {
  final _formulario = GlobalKey<FormState>();
  final _senhaAtual = TextEditingController();
  final _novaSenha = TextEditingController();
  final _confirmacao = TextEditingController();

  @override
  void dispose() {
    _senhaAtual.dispose();
    _novaSenha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  Future<void> _alterar() async {
    if (!_formulario.currentState!.validate()) return;
    final alterou = await ref
        .read(alterarSenhaControllerProvider.notifier)
        .alterar(senhaAtual: _senhaAtual.text, novaSenha: _novaSenha.text);
    if (!alterou || !mounted) return;

    // O SnackBar fica no ScaffoldMessenger do app e sobrevive ao voltar.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Senha alterada. Os outros aparelhos foram desconectados.',
        ),
      ),
    );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Rotas.perfil);
    }
  }

  @override
  Widget build(BuildContext context) {
    final envio = ref.watch(alterarSenhaControllerProvider);

    return Scaffold(
      appBar: const CabecalhoTela(titulo: 'Alterar senha'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: LarguraLimitada(
            child: Form(
              key: _formulario,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AvisoInline(
                      tipo: TipoAviso.info,
                      icone: AppIcones.info,
                      mensagem:
                          'Ao alterar a senha, você continua conectado neste '
                          'aparelho e precisará entrar de novo nos outros.',
                    ),
                    const SizedBox(height: 24),
                    CampoSenha(
                      controller: _senhaAtual,
                      rotulo: 'Senha atual',
                      validator: Validadores.senhaAtual,
                      autofillHints: const [AutofillHints.password],
                    ),
                    const SizedBox(height: 16),
                    CampoSenha(
                      controller: _novaSenha,
                      rotulo: 'Nova senha',
                      validator: Validadores.senhaNova,
                      autofillHints: const [AutofillHints.newPassword],
                    ),
                    const SizedBox(height: 16),
                    CampoSenha(
                      controller: _confirmacao,
                      rotulo: 'Confirmar nova senha',
                      validator: Validadores.confirmacaoSenha(
                        () => _novaSenha.text,
                      ),
                      autofillHints: const [AutofillHints.newPassword],
                      textInputAction: TextInputAction.done,
                      aoConfirmar: _alterar,
                    ),
                    const SizedBox(height: 24),
                    // 403 "Senha atual incorreta." aparece aqui, sem limpar
                    // os campos e sem deslogar.
                    if (envio.hasError) ...[
                      AvisoErro(
                        mensagem: ApiException.mensagemDe(envio.error!),
                      ),
                      const SizedBox(height: 16),
                    ],
                    BotaoPrincipal(
                      texto: 'Alterar senha',
                      carregando: envio.isLoading,
                      aoPressionar: _alterar,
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
