import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/dialogo_confirmacao.dart';
import '../../../../shared/widgets/largura_limitada.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../../auth/data/models/usuario.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../providers/perfil_provider.dart';
import '../widgets/cabecalho_perfil.dart';
import '../widgets/dialogo_excluir_conta.dart';
import '../widgets/formulario_nome.dart';

/// Perfil do aluno (US04): editar o nome, alterar a senha, sair e excluir a
/// conta. Abre por cima das abas (fora do shell), pelo ícone do AppBar.
class PerfilScreen extends ConsumerWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final carregamento = ref.watch(perfilProvider);
    // O usuário exibido vem do authProvider, que é atualizado na hora quando
    // o nome é salvo (e é o mesmo que alimenta a saudação do Início).
    final estadoAuth = ref.watch(authProvider);
    final usuario = estadoAuth is AuthAutenticado ? estadoAuth.usuario : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil'),
        // Depois de recarregar a página no navegador não há tela anterior:
        // a seta volta para o Início.
        leading: context.canPop()
            ? null
            : IconButton(
                tooltip: 'Voltar',
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.go(Rotas.inicio),
              ),
      ),
      // usuario só é null por um instante, quando a conta acaba de ser
      // excluída ou o aluno saiu e o go_router ainda vai levar ao login.
      body: usuario == null
          ? const Carregando()
          : carregamento.when(
              loading: () => const Carregando(),
              error: (erro, _) => _ErroAoCarregar(
                mensagem: ApiException.mensagemDe(erro),
                aoTentarNovamente: () => ref.invalidate(perfilProvider),
              ),
              data: (_) => _Conteudo(usuario: usuario),
            ),
    );
  }
}

class _Conteudo extends StatelessWidget {
  const _Conteudo({required this.usuario});

  final Usuario usuario;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: LarguraLimitada(
        larguraMaxima: 520,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CabecalhoPerfil(usuario: usuario),
            const SizedBox(height: 32),
            FormularioNome(usuario: usuario),
            const SizedBox(height: 32),
            const Divider(),
            const _AcoesDaConta(),
          ],
        ),
      ),
    );
  }
}

/// Segurança e saída: alterar senha, sair e excluir a conta.
class _AcoesDaConta extends ConsumerWidget {
  const _AcoesDaConta();

  Future<void> _sair(BuildContext context, WidgetRef ref) async {
    final confirmou = await confirmarAcao(
      context,
      titulo: 'Sair da conta?',
      mensagem: 'Você precisará entrar novamente para estudar.',
      rotuloConfirmar: 'Sair',
    );
    if (confirmou) await ref.read(authProvider.notifier).sair();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.lock_reset),
          title: const Text('Alterar senha'),
          subtitle: const Text('Os outros aparelhos serão desconectados.'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(Rotas.alterarSenha),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.logout),
          title: const Text('Sair'),
          onTap: () => _sair(context, ref),
        ),
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          iconColor: cores.error,
          textColor: cores.error,
          leading: const Icon(Icons.delete_forever_outlined),
          title: const Text('Excluir conta'),
          subtitle: const Text('Apaga sua conta e todos os seus dados.'),
          onTap: () => abrirDialogoExcluirConta(context),
        ),
      ],
    );
  }
}

/// Erro ao carregar o Perfil. O "Sair" continua disponível: sem servidor o
/// aluno ainda precisa conseguir sair da conta neste aparelho.
class _ErroAoCarregar extends ConsumerWidget {
  const _ErroAoCarregar({
    required this.mensagem,
    required this.aoTentarNovamente,
  });

  final String mensagem;
  final VoidCallback aoTentarNovamente;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MensagemErro(
              mensagem: mensagem,
              aoTentarNovamente: aoTentarNovamente,
            ),
            TextButton.icon(
              onPressed: () => ref.read(authProvider.notifier).sair(),
              icon: const Icon(Icons.logout),
              label: const Text('Sair da conta'),
            ),
          ],
        ),
      ),
    );
  }
}
