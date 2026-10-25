import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/utils/datas.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../../../shared/widgets/pagina_atualizavel.dart';
import '../../data/models/sessao.dart';
import '../../data/regras_sessao.dart';
import '../../providers/sessoes_provider.dart';
import 'cartao_em_andamento.dart';
import 'cartao_sessao.dart';
import 'com_relogio.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../shared/widgets/aviso_inline.dart';

/// Aba "Próximas" da Agenda: sessão em andamento em destaque e as próximas
/// sessões agrupadas por dia. O que já passou fica na aba "Histórico".
class AbaProximas extends ConsumerWidget {
  const AbaProximas({super.key});

  Future<void> _atualizar(WidgetRef ref) async {
    ref
      ..invalidate(agendaProvider)
      ..invalidate(catalogoAssuntosProvider);
    try {
      await ref.read(agendaProvider.future);
    } on Object {
      // O erro já aparece na tela pelo estado do provider.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agenda = ref.watch(agendaProvider);
    // Só serve para mostrar a matéria; se falhar, a agenda aparece sem ela.
    final catalogo = ref.watch(catalogoAssuntosProvider).value;
    Future<void> atualizar() => _atualizar(ref);

    return agenda.when(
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
      data: (sessoes) {
        final agora = DateTime.now();
        final organizada = organizarAgenda(sessoes, agora);
        // Sem nada em andamento nem agendado, o estado vazio convida a agendar.
        if (organizada.emAndamento.isEmpty && organizada.proximas.isEmpty) {
          return PaginaAtualizavel.centralizada(
            aoAtualizar: atualizar,
            centralizado: const _AgendaVazia(),
          );
        }
        // A situação ("Atrasada"...) depende do relógio: redesenha a cada
        // 30 s sem precisar ir ao servidor.
        return ComRelogio(
          intervalo: const Duration(seconds: 30),
          builder: (context, agora) => PaginaAtualizavel(
            aoAtualizar: atualizar,
            filhos: _conteudo(context, sessoes, catalogo, agora),
          ),
        );
      },
    );
  }

  List<Widget> _conteudo(
    BuildContext context,
    List<Sessao> sessoes,
    CatalogoAssuntos? catalogo,
    DateTime agora,
  ) {
    final tema = Theme.of(context);
    final agenda = organizarAgenda(sessoes, agora);
    final hoje = DataCalendario.hojeDoAluno(agora);
    void abrir(Sessao sessao) => context.go(Rotas.sessao(sessao.id));

    Widget cartao(Sessao sessao) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CartaoSessao(
        sessao: sessao,
        assunto: catalogo?.assunto(sessao.idAssunto),
        agora: agora,
        aoTocar: () => abrir(sessao),
      ),
    );

    // Sobrelinha do dia: "HOJE", "AMANHÃ", "TER., 27/10".
    Widget titulo(String texto) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 10),
      child: Text(texto.toUpperCase(), style: tema.textTheme.labelSmall),
    );

    return [
      for (final sessao in agenda.emAndamento) ...[
        CartaoEmAndamento(
          sessao: sessao,
          assunto: catalogo?.assunto(sessao.idAssunto),
          aoTocar: () => abrir(sessao),
        ),
        const SizedBox(height: 10),
      ],
      if (agenda.proximas.isEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: AvisoInline(
            tipo: TipoAviso.info,
            icone: AppIcones.hoje,
            titulo: 'Nenhuma sessão agendada',
            mensagem: 'Toque em “Agendar” para planejar a próxima.',
          ),
        ),
      for (final MapEntry(key: dia, value: doDia)
          in agenda.proximas.entries) ...[
        titulo(rotuloDoDia(dia, hoje)),
        for (final sessao in doDia) cartao(sessao),
      ],
      // Espaço para o botão "Agendar" não cobrir o último item.
      const SizedBox(height: 80),
    ];
  }
}

class _AgendaVazia extends StatelessWidget {
  const _AgendaVazia();

  @override
  Widget build(BuildContext context) {
    return EstadoVazio(
      icone: AppIcones.agenda,
      titulo: 'Nenhuma sessão agendada',
      mensagem:
          'Planeje seus horários de estudo: você recebe um lembrete '
          'antes e pode acompanhar o tempo com o timer.',
      acao: FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
        onPressed: () => context.go(Rotas.novaSessao),
        icon: const Icon(AppIcones.adicionar, size: 20),
        label: const Text('Agendar sessão'),
      ),
    );
  }
}
