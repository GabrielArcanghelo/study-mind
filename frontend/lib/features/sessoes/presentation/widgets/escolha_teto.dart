import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/aviso_inline.dart';
import '../../../../shared/widgets/dialogo_confirmacao.dart';
import '../../data/models/sessao.dart';
import '../../data/regras_sessao.dart';

/// Aviso de sessão imediata a menos de [avisoAntesDoTeto] do limite.
class AvisoPertoDoTeto extends StatelessWidget {
  const AvisoPertoDoTeto({
    super.key,
    required this.sessao,
    required this.agora,
  });

  final Sessao sessao;
  final DateTime agora;

  @override
  Widget build(BuildContext context) {
    final falta = formatarCronometro(tempoRestante(sessao, agora));
    final teto = formatarDuracao(sessao.duracao);

    return AvisoInline(
      tipo: TipoAviso.atencao,
      icone: AppIcones.ampulheta,
      mensagem:
          'Faltam $falta para o limite de $teto. Depois disso, o tempo '
          'não é mais contado.',
    );
  }
}

/// Sessão imediata que chegou ao teto: o aluno decide o que aconteceu.
///
/// As duas opções têm **o mesmo destaque** de propósito: quem estudou o tempo
/// todo conclui; quem esqueceu o cronômetro ligado descarta, sem registrar um
/// estudo que não aconteceu. A conclusão nunca é automática (RN01).
class EscolhaTeto extends StatelessWidget {
  const EscolhaTeto({
    super.key,
    required this.sessao,
    required this.agora,
    required this.carregando,
    required this.aoConcluir,
    required this.aoDescartar,
  });

  final Sessao sessao;
  final DateTime agora;
  final bool carregando;
  final VoidCallback aoConcluir;
  final VoidCallback aoDescartar;

  static const _alturaBotao = Size(0, 52);

  Future<void> _confirmarDescarte(BuildContext context) async {
    final confirmou = await confirmarAcao(
      context,
      titulo: 'Descartar sessão?',
      mensagem:
          'Nenhum tempo será registrado e a sessão não contará para a '
          'sua sequência nem para as suas metas.',
      rotuloConfirmar: 'Descartar',
      destrutiva: true,
    );
    if (confirmou) aoDescartar();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final teto = formatarDuracao(sessao.duracao);
    final aberta = formatarTempoAberta(tempoAberta(sessao, agora));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AvisoInline(
          tipo: TipoAviso.atencao,
          icone: AppIcones.timerEsgotado,
          mensagem:
              'Esta sessão está aberta há $aberta e chegou ao limite de '
              '$teto. Se você estudou esse tempo, conclua para registrar '
              '$teto. Se esqueceu o cronômetro ligado, descarte: nada é '
              'registrado.',
        ),
        const SizedBox(height: 16),
        if (carregando) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 12),
        ],
        // Mesmo fundo nos dois: nenhuma das escolhas é "a certa" (RN01).
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            minimumSize: _alturaBotao,
            backgroundColor: c.superficie,
            foregroundColor: c.tinta,
            side: BorderSide(color: c.borda),
          ),
          onPressed: carregando ? null : aoConcluir,
          icon: const Icon(AppIcones.confirmar, size: 20),
          label: Text('Concluir e registrar $teto'),
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            minimumSize: _alturaBotao,
            backgroundColor: c.superficie,
            foregroundColor: c.erroTexto,
            side: BorderSide(color: c.borda),
          ),
          onPressed: carregando ? null : () => _confirmarDescarte(context),
          icon: const Icon(AppIcones.excluir, size: 20),
          label: const Text('Descartar sessão'),
        ),
      ],
    );
  }
}
