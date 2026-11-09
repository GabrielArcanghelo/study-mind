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
import '../../../notificacoes/presentation/widgets/permissao_push.dart';
import '../../providers/perfil_provider.dart';
import '../widgets/cabecalho_perfil.dart';
import '../widgets/dialogo_excluir_conta.dart';
import '../widgets/formulario_nome.dart';
import '../widgets/seletor_tema.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/cabecalho_tela.dart';
import '../../../../shared/widgets/icone_em_quadrado.dart';

/// Perfil do aluno (US04): editar o nome, alterar o e-mail e a senha, sair e
/// excluir a conta. Abre por cima das abas (fora do shell), pelo ícone do AppBar.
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
      appBar: CabecalhoTela(
        titulo: 'Perfil',
        // Depois de recarregar a página no navegador não há tela anterior:
        // o voltar leva ao Início.
        aoVoltar: context.canPop()
            ? () => context.pop()
            : () => context.go(Rotas.inicio),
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
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      child: LarguraLimitada(
        larguraMaxima: 520,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CabecalhoPerfil(usuario: usuario),
            const SizedBox(height: 22),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRaios.folha - 4),
                side: BorderSide(color: context.coresSM.borda),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: FormularioNome(usuario: usuario),
              ),
            ),
            const SizedBox(height: 16),
            const SeletorTema(),
            const SizedBox(height: 16),
            const _AcoesDaConta(),
          ],
        ),
      ),
    );
  }
}

/// Notificações, segurança e saída: permissão de push (quando disponível),
/// alterar e-mail, alterar senha, sair e excluir a conta.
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
    final c = context.coresSM;
    const espaco = EdgeInsets.symmetric(horizontal: 18, vertical: 10);
    // As opções agrupadas num cartão, separadas por linhas.
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRaios.folha - 4),
        side: BorderSide(color: c.borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LinhaNotificacoesAparelho(espaco: espaco),
          ListTile(
            contentPadding: espaco,
            leading: const IconeEmQuadrado(icone: AppIcones.email, tamanho: 44),
            title: const Text('Alterar e-mail'),
            subtitle: const Text('Enviaremos um código para o novo e-mail.'),
            trailing: Icon(AppIcones.avancar, size: 20, color: c.textoSuave),
            onTap: () => context.push(Rotas.alterarEmail),
          ),
          const Divider(),
          ListTile(
            contentPadding: espaco,
            leading: const IconeEmQuadrado(icone: AppIcones.senha, tamanho: 44),
            title: const Text('Alterar senha'),
            subtitle: const Text('Os outros aparelhos serão desconectados.'),
            trailing: Icon(AppIcones.avancar, size: 20, color: c.textoSuave),
            onTap: () => context.push(Rotas.alterarSenha),
          ),
          const Divider(),
          ListTile(
            contentPadding: espaco,
            leading: const IconeEmQuadrado(
              icone: AppIcones.sair,
              tom: TomFuncao.neutro,
              tamanho: 44,
            ),
            title: const Text('Sair'),
            onTap: () => _sair(context, ref),
          ),
          const Divider(),
          ListTile(
            contentPadding: espaco,
            leading: const IconeEmQuadrado(
              icone: AppIcones.excluir,
              tom: TomFuncao.erro,
              tamanho: 44,
            ),
            title: Text(
              'Excluir conta',
              style: TextStyle(color: c.erroTexto, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text('Apaga sua conta e todos os seus dados.'),
            onTap: () => abrirDialogoExcluirConta(context),
          ),
        ],
      ),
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
              icon: const Icon(AppIcones.sair, size: 18),
              label: const Text('Sair da conta'),
            ),
          ],
        ),
      ),
    );
  }
}
