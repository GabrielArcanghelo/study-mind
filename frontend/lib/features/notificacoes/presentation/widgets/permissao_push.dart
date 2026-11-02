import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/tema_provider.dart';
import '../../../../shared/widgets/aviso_inline.dart';
import '../../../../shared/widgets/dialogo_confirmacao.dart';
import '../../../../shared/widgets/icone_em_quadrado.dart';
import '../../../../shared/widgets/largura_limitada.dart';
import '../../../../shared/widgets/pagina_atualizavel.dart';
import '../../data/cliente_fcm.dart';
import '../../providers/notificacoes_provider.dart';

/// Marca que o convite já apareceu neste aparelho: ele não volta a perguntar.
const chaveConviteLembretes = 'convite_lembretes_mostrado';

/// O site (ou o app) não pode reabrir um pedido recusado: só orientar.
String get orientacaoReativarPush => kIsWeb
    ? 'Clique no ícone à esquerda do endereço → Notificações → Permitir '
          'e recarregue a página.'
    : 'Abra as configurações do aparelho → Apps → Study Mind → Notificações '
          'e ative.';

/// Convite depois de agendar uma sessão, quando o benefício é óbvio. Só o
/// botão "Ativar lembretes" abre o pedido de permissão do navegador.
Future<void> convidarParaLembretes(BuildContext context, WidgetRef ref) async {
  final permissao = await ref.read(provedorTokenPushProvider).permissao();
  if (permissao != PermissaoPush.naoPerguntada) return;

  final preferencias = ref.read(sharedPreferencesProvider);
  if (preferencias.getBool(chaveConviteLembretes) ?? false) return;
  await preferencias.setBool(chaveConviteLembretes, true);
  if (!context.mounted) return;

  final quer = await confirmarAcao(
    context,
    titulo: 'Quer ser lembrado?',
    mensagem:
        'Avisamos 10 minutos antes de cada sessão, mesmo com o app em '
        'segundo plano. Para isso, vamos pedir sua permissão.',
    rotuloConfirmar: 'Ativar lembretes',
    rotuloCancelar: 'Agora não',
  );
  if (quer) await ref.read(ativarPushProvider)();
}

/// Aviso no topo da tela de Notificações: convida a ativar ou, se o aluno
/// negou, explica como reativar. Nos demais estados não ocupa espaço.
class AvisoPermissaoPush extends ConsumerWidget {
  const AvisoPermissaoPush({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aviso = switch (ref.watch(permissaoPushProvider).value) {
      PermissaoPush.naoPerguntada => AvisoInline(
        tipo: TipoAviso.info,
        icone: AppIcones.notificacoes,
        titulo: 'Ative os lembretes',
        mensagem: 'Receba os avisos das suas sessões e metas neste aparelho.',
        acao: FilledButton(
          onPressed: () => ref.read(ativarPushProvider)(),
          child: const Text('Ativar'),
        ),
      ),
      PermissaoPush.negada => AvisoInline(
        tipo: TipoAviso.atencao,
        icone: AppIcones.notificacoes,
        titulo: 'Notificações bloqueadas',
        mensagem: orientacaoReativarPush,
      ),
      _ => null,
    };
    if (aviso == null) return const SizedBox.shrink();
    return LarguraLimitada(
      larguraMaxima: PaginaAtualizavel.larguraPadrao,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: aviso,
      ),
    );
  }
}

/// Linha "Notificações neste aparelho" nas opções do Perfil, com a divisória.
/// Sem Firebase ou sem suporte no navegador, não aparece.
class LinhaNotificacoesAparelho extends ConsumerWidget {
  const LinhaNotificacoesAparelho({super.key, required this.espaco});

  final EdgeInsets espaco;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissao = ref.watch(permissaoPushProvider).value;
    final subtitulo = switch (permissao) {
      PermissaoPush.naoPerguntada => 'Toque para ativar os lembretes.',
      PermissaoPush.concedida => 'Ativadas',
      PermissaoPush.negada => 'Bloqueadas. $orientacaoReativarPush',
      _ => null,
    };
    if (subtitulo == null) return const SizedBox.shrink();

    final podeAtivar = permissao == PermissaoPush.naoPerguntada;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: espaco,
          leading: const IconeEmQuadrado(
            icone: AppIcones.notificacoes,
            tamanho: 44,
          ),
          title: const Text('Notificações neste aparelho'),
          subtitle: Text(subtitulo),
          trailing: podeAtivar
              ? Icon(
                  AppIcones.avancar,
                  size: 20,
                  color: context.coresSM.textoSuave,
                )
              : null,
          onTap: podeAtivar ? () => ref.read(ativarPushProvider)() : null,
        ),
        const Divider(),
      ],
    );
  }
}
