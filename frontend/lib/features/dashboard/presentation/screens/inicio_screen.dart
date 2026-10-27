import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/nivel_dominio.dart';
import '../../../../core/utils/datas.dart';
import '../../../../shared/widgets/aviso_inline.dart';
import '../../../../shared/widgets/cabecalho_tela.dart';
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
///
/// Em telas largas (navegador) o conteúdo vira uma grade de duas colunas.
class InicioScreen extends ConsumerWidget {
  const InicioScreen({super.key});

  /// A partir desta largura de conteúdo, os cartões ficam lado a lado.
  static const larguraGrade = 860.0;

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
    final largo = MediaQuery.sizeOf(context).width >= 1040;
    final larguraMaxima = largo ? 1120.0 : PaginaAtualizavel.larguraPadrao;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: larguraMaxima + 40),
                child: TituloAba(
                  sobrelinha: Datas.formatarDiaPorExtenso(DateTime.now()),
                  titulo: saudacao,
                  acoes: [
                    const SinoNotificacoes(),
                    // No navegador o perfil já está no menu lateral.
                    if (MediaQuery.sizeOf(context).width < 600)
                      const BotaoPerfil(),
                  ],
                ),
              ),
            ),
            Expanded(
              child: dashboard.when(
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
                  larguraMaxima: larguraMaxima,
                  margemTopo: 8,
                  filhos: [
                    LayoutBuilder(
                      builder: (context, restricoes) =>
                          restricoes.maxWidth >= larguraGrade
                          ? _Grade(dados: dados)
                          : _Coluna(dados: dados),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _abrir(BuildContext context, DominioMateria materia) =>
    context.go(Rotas.dominioMateria(materia.id));

/// Celular: um cartão embaixo do outro.
class _Coluna extends StatelessWidget {
  const _Coluna({required this.dados});

  final Dashboard dados;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BotaoEstudarAgora(),
        const SizedBox(height: 14),
        CartaoSequencia(sequencia: dados.sequencia),
        const SizedBox(height: 14),
        CartaoMetas(metas: dados.metas),
        const SizedBox(height: 28),
        _SecaoDominio(materias: dados.materias),
      ],
    );
  }
}

/// Navegador: destaque + sequência numa linha; metas + domínio na outra.
class _Grade extends StatelessWidget {
  const _Grade({required this.dados});

  final Dashboard dados;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(
                flex: 3,
                child: BotaoEstudarAgora(horizontal: true),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: CartaoSequencia(sequencia: dados.sequencia),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: CartaoMetas(metas: dados.metas)),
            const SizedBox(width: 16),
            Expanded(child: _SecaoDominio(materias: dados.materias)),
          ],
        ),
      ],
    );
  }
}

/// "Domínio por matéria": gráfico + lista de cartões com o nível.
class _SecaoDominio extends StatelessWidget {
  const _SecaoDominio({required this.materias});

  final List<DominioMateria> materias;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    if (materias.isEmpty) {
      return EstadoVazio(
        icone: AppIcones.estudar,
        titulo: 'Nenhuma matéria ainda',
        mensagem: 'Crie suas matérias para acompanhar seu domínio aqui.',
        acao: FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: () => context.go(Rotas.estudar),
          icon: const Icon(AppIcones.seta, size: 20),
          label: const Text('Ir para Estudar'),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Domínio por matéria',
                style: tema.textTheme.titleLarge,
              ),
            ),
            // Link de texto, no lugar do "Ver tudo" do design (03-Inicio).
            TextButton.icon(
              onPressed: () => context.go(Rotas.desempenho()),
              icon: const Icon(AppIcones.desempenho, size: 18),
              label: const Text('Ver desempenho'),
            ),
          ],
        ),
        Text(
          'Começando pelo que mais precisa de estudo.',
          style: tema.textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        _GraficoMaterias(materias: materias),
        const SizedBox(height: 14),
        for (final materia in materias) ...[
          CartaoDominioMateria(
            materia: materia,
            aoTocar: () => _abrir(context, materia),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Gráfico só com as matérias já estudadas (as outras não têm coeficiente).
/// As barras usam a cor do nível de domínio, como os cartões.
class _GraficoMaterias extends StatelessWidget {
  const _GraficoMaterias({required this.materias});

  final List<DominioMateria> materias;

  @override
  Widget build(BuildContext context) {
    final estudadas = materias
        .where((materia) => materia.coeficienteMedio != null)
        .toList();
    if (estudadas.isEmpty) {
      return const AvisoInline(
        tipo: TipoAviso.info,
        icone: AppIcones.dominio,
        mensagem: 'Revise flashcards ou responda questionários para ver seu domínio aqui.',
      );
    }
    final c = context.coresSM;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 14, 26, 8),
        child: GraficoDominio(
          barras: [
            for (final materia in estudadas)
              (
                rotulo: materia.nome,
                valor: materia.coeficienteMedio!,
                cor: coresDoNivel(
                  nivelDeDominio(materia.coeficienteMedio),
                  c,
                ).barra,
              ),
          ],
          aoTocar: (indice) => _abrir(context, estudadas[indice]),
        ),
      ),
    );
  }
}
