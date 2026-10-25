import 'package:flutter/material.dart';

import '../../../../core/utils/datas.dart';
import '../../../../shared/widgets/dialogo_confirmacao.dart';
import '../../data/models/sessao.dart';
import '../../data/regras_sessao.dart';

/// Texto explicativo conforme a situação (atraso, perdida, tempo estudado...).
class AvisoDaSituacao extends StatelessWidget {
  const AvisoDaSituacao({
    super.key,
    required this.sessao,
    required this.situacao,
  });

  final Sessao sessao;
  final SituacaoSessao situacao;

  @override
  Widget build(BuildContext context) {
    final duracao = formatarDuracao(sessao.duracao);
    final inicio = Datas.formatarHora(sessao.inicioPrevisto);

    final (icone, texto) = switch (situacao) {
      SituacaoSessao.agendada => (
        Icons.notifications_outlined,
        'Você receberá um lembrete alguns minutos antes do início.',
      ),
      SituacaoSessao.horaDeComecar || SituacaoSessao.atrasada => (
        Icons.info_outline,
        'Esta sessão estava marcada para $inicio. Ao iniciar agora, o '
            'timer contará a duração completa ($duracao).',
      ),
      SituacaoSessao.emAndamento when sessao.imediata => (
        Icons.timer_outlined,
        'Iniciada às ${_hora(sessao.iniciadaEm)}. Você pode sair desta '
            'tela: o tempo continua contando, até o limite de $duracao.',
      ),
      SituacaoSessao.emAndamento => (
        Icons.timer_outlined,
        'Iniciada às ${_hora(sessao.iniciadaEm)}. Você pode sair desta '
            'tela: o tempo continua contando.',
      ),
      // A explicação completa fica em `EscolhaTeto`, logo abaixo.
      SituacaoSessao.limiteAtingido => (
        Icons.timer_off_outlined,
        'Iniciada às ${_hora(sessao.iniciadaEm)}.',
      ),
      SituacaoSessao.tempoEsgotado => (
        Icons.celebration_outlined,
        'Tempo concluído! Toque em “Concluir sessão” para registrar seu '
            'estudo.',
      ),
      SituacaoSessao.concluida => (
        Icons.check_circle_outline,
        _textoConcluida(),
      ),
      SituacaoSessao.perdida => (
        Icons.event_busy_outlined,
        'O horário desta sessão terminou sem que ela fosse iniciada.',
      ),
      SituacaoSessao.cancelada => (
        Icons.block_outlined,
        'Sessão cancelada. Ela não conta tempo de estudo nem sequência.',
      ),
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone),
        const SizedBox(width: 12),
        Expanded(child: Text(texto)),
      ],
    );
  }

  String _textoConcluida() {
    final estudado = tempoEstudado(sessao);
    final quanto = estudado == null || estudado.inMinutes < 1
        ? 'menos de 1 min'
        : formatarDuracao(estudado);
    return 'Concluída às ${_hora(sessao.concluidaEm)}. '
        'Você estudou $quanto.';
  }

  static String _hora(DateTime? instante) =>
      instante == null ? '--:--' : Datas.formatarHora(instante);
}

/// Botões disponíveis para o estado atual da sessão.
class BotoesSessao extends StatelessWidget {
  const BotoesSessao({
    super.key,
    required this.sessao,
    required this.agora,
    required this.carregando,
    required this.aoIniciar,
    required this.aoConcluir,
    required this.aoCancelar,
  });

  final Sessao sessao;
  final DateTime agora;
  final bool carregando;
  final VoidCallback aoIniciar;
  final VoidCallback aoConcluir;
  final VoidCallback aoCancelar;

  static const _alturaBotao = Size(0, 52);

  Future<void> _confirmarConclusao(BuildContext context) async {
    final restante = tempoRestante(sessao, agora);
    // A imediata não tem "fim": concluir é o caminho normal, sem diálogo.
    if (!sessao.imediata && restante > Duration.zero) {
      final confirmou = await confirmarAcao(
        context,
        titulo: 'Concluir antes do fim?',
        mensagem:
            'Ainda faltam ${formatarCronometro(restante)}. O tempo '
            'registrado será só o que você estudou até agora.',
        rotuloConfirmar: 'Concluir',
      );
      if (!confirmou) return;
    }
    aoConcluir();
  }

  /// Na imediata, "cancelar" é descartar: ela nunca esteve na agenda.
  String get _rotuloCancelar =>
      sessao.imediata ? 'Descartar sessão' : 'Cancelar sessão';

  Future<void> _confirmarCancelamento(BuildContext context) async {
    final confirmou = await confirmarAcao(
      context,
      titulo: '$_rotuloCancelar?',
      mensagem: sessao.status == StatusSessao.emAndamento
          ? 'O tempo estudado nesta sessão não será registrado e ela não '
                'contará para a sua sequência.'
          : 'A sessão sai da sua agenda de próximas sessões.',
      rotuloConfirmar: _rotuloCancelar,
      destrutiva: true,
    );
    if (confirmou) aoCancelar();
  }

  @override
  Widget build(BuildContext context) {
    final botoes = <Widget>[
      if (podeIniciar(sessao, agora))
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: _alturaBotao),
          onPressed: carregando ? null : aoIniciar,
          icon: const Icon(Icons.play_arrow),
          label: const Text('Iniciar sessão'),
        ),
      if (podeConcluir(sessao))
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: _alturaBotao),
          onPressed: carregando ? null : () => _confirmarConclusao(context),
          icon: const Icon(Icons.check),
          label: const Text('Concluir sessão'),
        ),
      if (podeCancelar(sessao, agora))
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: _alturaBotao),
          onPressed: carregando ? null : () => _confirmarCancelamento(context),
          icon: const Icon(Icons.close),
          label: Text(_rotuloCancelar),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (carregando) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 12),
        ],
        for (final (indice, botao) in botoes.indexed) ...[
          if (indice > 0) const SizedBox(height: 12),
          botao,
        ],
      ],
    );
  }
}
