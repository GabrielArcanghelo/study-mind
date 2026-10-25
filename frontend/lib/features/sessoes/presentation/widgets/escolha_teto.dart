import 'package:flutter/material.dart';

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
    final cores = Theme.of(context).colorScheme;
    final falta = formatarCronometro(tempoRestante(sessao, agora));
    final teto = formatarDuracao(sessao.duracao);

    return _Caixa(
      fundo: cores.tertiaryContainer,
      texto: cores.onTertiaryContainer,
      icone: Icons.hourglass_bottom,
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
    final cores = Theme.of(context).colorScheme;
    final teto = formatarDuracao(sessao.duracao);
    final aberta = formatarTempoAberta(tempoAberta(sessao, agora));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Caixa(
          fundo: cores.errorContainer,
          texto: cores.onErrorContainer,
          icone: Icons.timer_off_outlined,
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
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(minimumSize: _alturaBotao),
          onPressed: carregando ? null : aoConcluir,
          icon: const Icon(Icons.check),
          label: Text('Concluir e registrar $teto'),
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(minimumSize: _alturaBotao),
          onPressed: carregando ? null : () => _confirmarDescarte(context),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Descartar sessão'),
        ),
      ],
    );
  }
}

class _Caixa extends StatelessWidget {
  const _Caixa({
    required this.fundo,
    required this.texto,
    required this.icone,
    required this.mensagem,
  });

  final Color fundo;
  final Color texto;
  final IconData icone;
  final String mensagem;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, color: texto),
          const SizedBox(width: 12),
          Expanded(
            child: Text(mensagem, style: TextStyle(color: texto)),
          ),
        ],
      ),
    );
  }
}
