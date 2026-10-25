import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../auth/presentation/widgets/campo_senha.dart';
import '../../providers/perfil_provider.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/icone_em_quadrado.dart';

/// Abre o diálogo de exclusão da conta. Se der certo, o app vai para o login
/// sozinho (o go_router reage ao estado de autenticação).
Future<void> abrirDialogoExcluirConta(BuildContext context) {
  return showDialog<void>(
    context: context,
    // Fora do diálogo não fecha: evita perder a senha digitada por engano.
    barrierDismissible: false,
    builder: (_) => const DialogoExcluirConta(),
  );
}

/// Confirmação explícita da exclusão (LGPD): explica o que será apagado,
/// pede a senha atual e exige marcar a caixa "Entendo que...". O botão só
/// fica habilitado com as duas coisas.
class DialogoExcluirConta extends ConsumerStatefulWidget {
  const DialogoExcluirConta({super.key});

  @override
  ConsumerState<DialogoExcluirConta> createState() =>
      _DialogoExcluirContaState();
}

class _DialogoExcluirContaState extends ConsumerState<DialogoExcluirConta> {
  final _formulario = GlobalKey<FormState>();
  final _senha = TextEditingController();
  bool _entendi = false;

  @override
  void dispose() {
    _senha.dispose();
    super.dispose();
  }

  bool get _podeExcluir => _entendi && _senha.text.isNotEmpty;

  Future<void> _excluir() async {
    if (!_podeExcluir || !_formulario.currentState!.validate()) return;
    final excluiu = await ref
        .read(excluirContaControllerProvider.notifier)
        .excluir(_senha.text);
    // Em geral o redirect para o login já fechou o diálogo; se não, fecha aqui.
    if (excluiu && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final envio = ref.watch(excluirContaControllerProvider);
    final c = context.coresSM;

    return AlertDialog(
      icon: const Align(
        alignment: Alignment.centerLeft,
        child: IconeEmQuadrado(
          icone: AppIcones.alerta,
          tom: TomFuncao.erro,
          tamanho: 56,
        ),
      ),
      title: Text(
        'Excluir conta?',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Todos os seus dados serão apagados permanentemente: '
                  'matérias, assuntos, anotações, flashcards, questionários, '
                  'sessões, metas, notificações e conversas com a IA. '
                  'Essa ação não pode ser desfeita.',
                ),
                const SizedBox(height: 16),
                CampoSenha(
                  controller: _senha,
                  rotulo: 'Senha atual',
                  validator: Validadores.senhaAtual,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  aoConfirmar: _excluir,
                  aoAlterar: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                const SizedBox(height: 8),
                // Material (e não DecoratedBox): o ListTile pinta o toque nele.
                Material(
                  color: c.fundo,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: CheckboxListTile(
                    value: _entendi,
                    onChanged: envio.isLoading
                        ? null
                        : (valor) => setState(() => _entendi = valor ?? false),
                    activeColor: c.erro,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      'Entendo que todos os meus dados serão apagados e que '
                      'isso não pode ser desfeito.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ),
                if (envio.hasError) ...[
                  const SizedBox(height: 8),
                  AvisoErro(mensagem: ApiException.mensagemDe(envio.error!)),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(110, 48)),
          onPressed: envio.isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(130, 48),
            backgroundColor: c.erroBotao,
            foregroundColor: c.noErroBotao,
          ),
          onPressed: _podeExcluir && !envio.isLoading ? _excluir : null,
          child: envio.isLoading
              ? SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.noErroBotao,
                  ),
                )
              : const Text('Excluir conta'),
        ),
      ],
    );
  }
}
