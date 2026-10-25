import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../../../shared/widgets/pagina_atualizavel.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../metas/presentation/widgets/cartao_metas.dart';
import '../../../notificacoes/presentation/widgets/sino_notificacoes.dart';
import '../../../perfil/presentation/widgets/botao_perfil.dart';
import '../../../sessoes/presentation/widgets/botao_estudar_agora.dart';
import '../../../sessoes/providers/sessoes_provider.dart';
import '../../data/models/dominio.dart';
import '../../providers/dashboard_provider.dart';
import '../widgets/cartao_dominio_materia.dart';
import '../widgets/cartao_sequencia.dart';
import '../widgets/grafico_dominio.dart';

/// Aba Início: "Estudar agora" no topo (US06), sequência de estudos em
/// destaque, metas e domínio por matéria.
/// Matérias e barras vêm do pior para o melhor domínio (o que precisa de
/// estudo aparece primeiro); tocar numa delas abre o detalhamento.
class InicioScreen extends ConsumerWidget {
  const InicioScreen({super.key});

  Future<void> _atualizar(WidgetRef ref) async {
    ref
      ..invalidate(dashboardProvider)
      ..invalidate(contextoEstudarAgoraProvider);
    try {
      await ref.read(dashboardProvider.future);
    } on Object {
      // O erro já aparece na tela pelo estado do provider.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardProvider);
    final estadoAuth = ref.watch(authProvider);
    final saudacao = estadoAuth is AuthAutenticado
        ? 'Olá, ${estadoAuth.usuario.primeiroNome}!'
        : 'Olá!';
    Future<void> atualizar() => _atualizar(ref);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Início'),
        actions: const [SinoNotificacoes(), BotaoPerfil()],
      ),
      body: dashboard.when(
        // Mantém os dados na tela enquanto recarrega (ao voltar para a aba).
        skipLoadingOnReload: true,
        loading: () => PaginaAtualizavel.centralizada(
          aoAtualizar: atualizar,
          centralizado: const Carregando(),
        ),
        error: (erro, _) => PaginaAtualizavel.centralizada(
          aoAtualizar: atualizar,
          centralizado: MensagemErro(
            mensagem: ApiException.mensagemDe(erro),
            aoTentarNovamente: atualizar,
          ),
        ),
        data: (dados) => PaginaAtualizavel(
          aoAtualizar: atualizar,
          filhos: _conteudo(context, saudacao, dados),
        ),
      ),
    );
  }

  List<Widget> _conteudo(
    BuildContext context,
    String saudacao,
    Dashboard dados,
  ) {
    final tema = Theme.of(context);
    final materias = dados.materias;
    void abrir(DominioMateria materia) =>
        context.go(Rotas.dominioMateria(materia.id));

    return [
      Text(saudacao, style: tema.textTheme.headlineSmall),
      const SizedBox(height: 16),
      const BotaoEstudarAgora(),
      const SizedBox(height: 16),
      CartaoSequencia(sequencia: dados.sequencia),
      const SizedBox(height: 16),
      CartaoMetas(metas: dados.metas),
      const SizedBox(height: 24),
      if (materias.isEmpty)
        EstadoVazio(
          icone: Icons.school_outlined,
          titulo: 'Nenhuma matéria ainda',
          mensagem: 'Crie suas matérias para acompanhar seu domínio aqui.',
          acao: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: () => context.go(Rotas.estudar),
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Ir para Estudar'),
          ),
        )
      else ...[
        Text('Domínio por matéria', style: tema.textTheme.titleLarge),
        Text(
          'Começando pelo que mais precisa de estudo.',
          style: tema.textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        _GraficoMaterias(materias: materias, aoTocar: abrir),
        const SizedBox(height: 16),
        for (final materia in materias) ...[
          CartaoDominioMateria(materia: materia, aoTocar: () => abrir(materia)),
          const SizedBox(height: 8),
        ],
      ],
    ];
  }
}

/// Gráfico só com as matérias já estudadas (as outras não têm coeficiente).
class _GraficoMaterias extends StatelessWidget {
  const _GraficoMaterias({required this.materias, required this.aoTocar});

  final List<DominioMateria> materias;
  final ValueChanged<DominioMateria> aoTocar;

  @override
  Widget build(BuildContext context) {
    final estudadas = materias
        .where((materia) => materia.coeficienteMedio != null)
        .toList();
    if (estudadas.isEmpty) {
      return const _AvisoSemDominio(
        'Revise flashcards ou responda questionários para ver seu domínio aqui.',
      );
    }
    return GraficoDominio(
      barras: [
        for (final materia in estudadas)
          (
            rotulo: materia.nome,
            valor: materia.coeficienteMedio!,
            cor: corDaMateria(context, materia),
          ),
      ],
      aoTocar: (indice) => aoTocar(estudadas[indice]),
    );
  }
}

class _AvisoSemDominio extends StatelessWidget {
  const _AvisoSemDominio(this.mensagem);

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.insights_outlined),
            const SizedBox(width: 12),
            Expanded(child: Text(mensagem)),
          ],
        ),
      ),
    );
  }
}
