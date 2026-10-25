import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/paleta_materias.dart';
import '../../../../shared/widgets/cabecalho_tela.dart';
import '../../../../shared/widgets/seletor_abas.dart';
import '../../../anotacoes/presentation/widgets/anotacoes_aba.dart';
import '../../../flashcards/presentation/widgets/flashcards_aba.dart';
import '../../../questionarios/presentation/widgets/questionarios_aba.dart';
import '../../data/models/assunto.dart';
import '../../providers/materias_provider.dart';

/// Abas da tela do assunto. O `name` é o valor de `?aba=` na URL.
enum AbaAssunto {
  anotacoes('Anotações', AppIcones.anotacoes),
  flashcards('Flashcards', AppIcones.flashcards),
  questionarios('Questionários', AppIcones.questionario);

  const AbaAssunto(this.rotulo, this.icone);

  final String rotulo;
  final IconData icone;

  /// `null` quando a URL não indica a aba (ou indica uma desconhecida).
  static AbaAssunto? daUrl(String? valor) =>
      values.where((aba) => aba.name == valor).firstOrNull;
}

/// Tela de um assunto, com as abas Anotações · Flashcards · Questionários.
class AssuntoScreen extends ConsumerStatefulWidget {
  const AssuntoScreen({
    super.key,
    required this.materiaId,
    required this.assuntoId,
    this.aba,
  });

  final int materiaId;
  final int assuntoId;

  /// Aba indicada na URL. `null` = abre em Anotações e, depois, mantém a
  /// aba atual. Isso importa nas rotas filhas (ex.: um questionário aberto),
  /// cuja URL não tem `?aba=`: a tela por baixo não deve trocar de aba.
  final AbaAssunto? aba;

  @override
  ConsumerState<AssuntoScreen> createState() => _AssuntoScreenState();
}

class _AssuntoScreenState extends ConsumerState<AssuntoScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _abas = TabController(
    length: AbaAssunto.values.length,
    initialIndex: (widget.aba ?? AbaAssunto.anotacoes).index,
    vsync: this,
  )..addListener(_aoTrocarAba);

  AssuntoRef get _assunto =>
      (materiaId: widget.materiaId, assuntoId: widget.assuntoId);

  /// Grava a aba na URL, para que recarregar o navegador volte nela.
  void _aoTrocarAba() {
    if (_abas.indexIsChanging) return;
    final aba = AbaAssunto.values[_abas.index];
    context.go(
      Rotas.assuntoNaAba(widget.materiaId, widget.assuntoId, aba.name),
    );
  }

  @override
  void didUpdateWidget(AssuntoScreen antigo) {
    super.didUpdateWidget(antigo);
    // A URL mudou por fora (ex.: voltar no navegador): acompanha a aba.
    // Sem o listener: estamos no meio de um build, e a URL já está certa.
    final aba = widget.aba;
    if (aba != null && aba.index != _abas.index) {
      _abas
        ..removeListener(_aoTrocarAba)
        ..index = aba.index
        ..addListener(_aoTrocarAba);
    }
  }

  @override
  void dispose() {
    _abas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Não existe GET de assunto individual: o nome vem da lista da matéria.
    final nomeAssunto = ref
        .watch(assuntosProvider(widget.materiaId))
        .value
        ?.where((assunto) => assunto.id == widget.assuntoId)
        .firstOrNull
        ?.nome;

    final materia = ref.watch(materiaProvider(widget.materiaId)).value;

    return Scaffold(
      appBar: CabecalhoTela(
        // Sobrelinha: a matéria, na cor dela.
        sobrelinha: materia?.nome,
        corSobrelinha: context.coresMateria(materia?.cor).texto,
        titulo: nomeAssunto ?? 'Assunto',
        inferior: SeletorAbas(
          controller: _abas,
          abas: [for (final aba in AbaAssunto.values) aba.rotulo],
        ),
      ),
      body: TabBarView(
        controller: _abas,
        children: [
          AnotacoesAba(assunto: _assunto),
          FlashcardsAba(assunto: _assunto),
          QuestionariosAba(assunto: _assunto),
        ],
      ),
    );
  }
}
