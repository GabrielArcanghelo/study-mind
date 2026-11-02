import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/utils/datas.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/carregando.dart';
import '../../../../shared/widgets/estado_vazio.dart';
import '../../../../shared/widgets/mensagem_erro.dart';
import '../../../notificacoes/presentation/widgets/permissao_push.dart';
import '../../data/regras_sessao.dart';
import '../../providers/acoes_sessao_provider.dart';
import '../../providers/sessoes_provider.dart';
import '../widgets/campo_toque.dart';
import '../widgets/seletor_materia_assunto.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../shared/widgets/aviso_inline.dart';
import '../../../../shared/widgets/cabecalho_tela.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';

/// Agendar uma sessão: matéria/assunto, título, data, horário e duração.
class SessaoFormScreen extends ConsumerWidget {
  const SessaoFormScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogo = ref.watch(catalogoAssuntosProvider);

    return Scaffold(
      appBar: const CabecalhoTela(titulo: 'Agendar sessão'),
      body: catalogo.when(
        loading: () => const Carregando(),
        error: (erro, _) => MensagemErro(
          mensagem: ApiException.mensagemDe(erro),
          aoTentarNovamente: () => ref.invalidate(catalogoAssuntosProvider),
        ),
        data: (catalogo) => catalogo.materias.any((m) => m.assuntos.isNotEmpty)
            ? _Formulario(catalogo: catalogo)
            : EstadoVazio(
                icone: AppIcones.assunto,
                titulo: 'Nenhum assunto para estudar',
                mensagem:
                    'A sessão é ligada a um assunto. Crie uma matéria '
                    'e um assunto na aba Estudar.',
                acao: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () => context.go(Rotas.estudar),
                  icon: const Icon(AppIcones.seta, size: 20),
                  label: const Text('Ir para Estudar'),
                ),
              ),
      ),
    );
  }
}

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario({required this.catalogo});

  final CatalogoAssuntos catalogo;

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  static const _duracoes = [15, 25, 30, 45, 60, 90, 120, 180];

  final _formulario = GlobalKey<FormState>();
  final _titulo = TextEditingController();

  int? _materiaId;
  AssuntoDoCatalogo? _assunto;

  /// Enquanto o aluno não mexer no título, ele acompanha matéria e assunto.
  bool _tituloEditado = false;

  /// Dia e horário no relógio do aluno (UTC-3). Só viram instante (UTC) em
  /// [_inicio], pelo `Datas.instanteDoAluno`.
  late DataCalendario _dia;
  late TimeOfDay _hora;
  Duration _duracao = const Duration(minutes: 60);
  String? _erroHorario;

  @override
  void initState() {
    super.initState();
    final sugestao = proximaMeiaHora(DateTime.now());
    final noAluno = Datas.paraAluno(sugestao);
    _dia = DataCalendario.doInstante(sugestao);
    _hora = TimeOfDay(hour: noAluno.hour, minute: noAluno.minute);
  }

  @override
  void dispose() {
    _titulo.dispose();
    super.dispose();
  }

  DateTime get _inicio => Datas.instanteDoAluno(_dia, _hora.hour, _hora.minute);

  void _escolherMateria(int? id) {
    setState(() {
      _materiaId = id;
      _assunto = null;
    });
    _sugerirTitulo();
  }

  void _escolherAssunto(AssuntoDoCatalogo? assunto) {
    setState(() => _assunto = assunto);
    _sugerirTitulo();
  }

  void _sugerirTitulo() {
    if (_tituloEditado) return;
    final assunto = _assunto;
    _titulo.text = assunto == null
        ? ''
        : '${assunto.materiaNome} — ${assunto.assuntoNome}';
  }

  Future<void> _escolherDia() async {
    final hoje = DataCalendario.hojeDoAluno();
    // O seletor trabalha com DateTime; só ano, mês e dia são usados.
    final escolhido = await showDatePicker(
      context: context,
      initialDate: DateTime(_dia.ano, _dia.mes, _dia.dia),
      firstDate: DateTime(hoje.ano, hoje.mes, hoje.dia),
      lastDate: DateTime(hoje.ano + 1, hoje.mes, hoje.dia),
    );
    if (escolhido == null || !mounted) return;
    setState(() {
      _dia = DataCalendario(escolhido.year, escolhido.month, escolhido.day);
      _erroHorario = null;
    });
  }

  Future<void> _escolherHora() async {
    final escolhida = await showTimePicker(
      context: context,
      initialTime: _hora,
    );
    if (escolhida == null || !mounted) return;
    setState(() {
      _hora = escolhida;
      _erroHorario = null;
    });
  }

  Future<void> _salvar() async {
    final valido = _formulario.currentState!.validate();
    // O back-end recusa (400) sessão no passado; avisamos antes de enviar.
    final noFuturo = _inicio.isAfter(DateTime.now());
    setState(() {
      _erroHorario = noFuturo ? null : 'Escolha um horário no futuro.';
    });
    final assunto = _assunto;
    if (!valido || !noFuturo || assunto == null) return;

    final salvou = await ref
        .read(sessaoFormControllerProvider.notifier)
        .criar(
          titulo: _titulo.text,
          idAssunto: assunto.assuntoId,
          inicio: _inicio,
          duracao: _duracao,
        );
    if (!salvou || !mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Sessão agendada.')));
    await convidarParaLembretes(context, ref);
    if (!mounted) return;
    context.go(Rotas.agenda);
  }

  @override
  Widget build(BuildContext context) {
    final envio = ref.watch(sessaoFormControllerProvider);
    final habilitado = !envio.isLoading;
    final fim = _inicio.add(_duracao);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _formulario,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (envio.hasError) ...[
                  AvisoErro(mensagem: ApiException.mensagemDe(envio.error!)),
                  const SizedBox(height: 16),
                ],
                SeletorMateriaAssunto(
                  catalogo: widget.catalogo,
                  materiaId: _materiaId,
                  assuntoId: _assunto?.assuntoId,
                  habilitado: habilitado,
                  aoEscolherMateria: _escolherMateria,
                  aoEscolherAssunto: _escolherAssunto,
                ),
                const SizedBox(height: 16),
                CampoComRotulo(
                  rotulo: 'Título',
                  child: TextFormField(
                    controller: _titulo,
                    enabled: habilitado,
                    textCapitalization: TextCapitalization.sentences,
                    validator: Validadores.tituloSessao,
                    onChanged: (_) => _tituloEditado = true,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: CampoToque(
                        rotulo: 'Data',
                        valor: _dia.formatar(),
                        icone: AppIcones.data,
                        aoTocar: habilitado ? _escolherDia : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CampoToque(
                        rotulo: 'Início',
                        valor: Datas.formatarHora(_inicio),
                        icone: AppIcones.relogio,
                        aoTocar: habilitado ? _escolherHora : null,
                        erro: _erroHorario,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                CampoComRotulo(
                  rotulo: 'Duração',
                  child: DropdownButtonFormField<Duration>(
                    initialValue: _duracao,
                    icon: const Icon(AppIcones.expandir, size: 20),
                    decoration: InputDecoration(
                      helperText:
                          'Termina às ${Datas.formatarHora(fim)}'
                          '${DataCalendario.doInstante(fim) == _dia ? '' : ' do dia seguinte'}.',
                    ),
                    onChanged: habilitado
                        ? (valor) =>
                              setState(() => _duracao = valor ?? _duracao)
                        : null,
                    items: [
                      for (final minutos in _duracoes)
                        DropdownMenuItem(
                          value: Duration(minutes: minutos),
                          child: Text(
                            formatarDuracao(Duration(minutes: minutos)),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const AvisoInline(
                  tipo: TipoAviso.info,
                  icone: AppIcones.notificacoes,
                  mensagem:
                      'Você receberá um lembrete alguns minutos antes do '
                      'início.',
                ),
                const SizedBox(height: 24),
                BotaoPrincipal(
                  texto: 'Agendar',
                  carregando: envio.isLoading,
                  aoPressionar: _salvar,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
