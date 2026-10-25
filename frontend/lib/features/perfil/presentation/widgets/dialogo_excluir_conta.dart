import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../auth/presentation/widgets/campo_senha.dart';
import '../../providers/perfil_provider.dart';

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
    final cores = Theme.of(context).colorScheme;

    return AlertDialog(
      icon: Icon(Icons.warning_amber_rounded, color: cores.error),
      title: const Text('Excluir conta?'),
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
                CheckboxListTile(
                  value: _entendi,
                  onChanged: envio.isLoading
                      ? null
                      : (valor) => setState(() => _entendi = valor ?? false),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'Entendo que todos os meus dados serão apagados e que '
                    'isso não pode ser desfeito.',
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
        TextButton(
          onPressed: envio.isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(88, 48),
            backgroundColor: cores.error,
            foregroundColor: cores.onError,
          ),
          onPressed: _podeExcluir && !envio.isLoading ? _excluir : null,
          child: envio.isLoading
              ? SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: cores.onError,
                  ),
                )
              : const Text('Excluir conta'),
        ),
      ],
    );
  }
}
