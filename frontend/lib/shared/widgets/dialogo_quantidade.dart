import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_icones.dart';
import '../../core/theme/app_medidas.dart';
import '../../core/theme/cores_study_mind.dart';
import '../../core/theme/dificuldade.dart';
import '../../core/utils/banca.dart';
import '../../core/utils/validadores.dart';
import 'botao_opcao.dart';
import 'botao_principal.dart';
import 'folha_inferior.dart';
import 'secao_estilo_banca.dart';

/// Escolha do aluno na folha de geração com IA.
class ConfigGeracao {
  const ConfigGeracao({
    required this.quantidade,
    required this.dificuldade,
    this.estilo = EstiloBanca.generico,
  });

  final int quantidade;
  final Dificuldade dificuldade;

  /// Só nos questionários; nos flashcards é sempre o genérico.
  final EstiloBanca estilo;
}

/// Pergunta quantos itens gerar com IA e em qual nível de dificuldade, numa
/// folha inferior com o seletor −/+, atalhos (5, 10, 20, máximo) e os três
/// níveis (padrão: médio). Devolve `null` se o aluno cancelar.
///
/// Com [comEstiloDeBanca] (questionários), mostra também o estilo de banca
/// e o formato das alternativas.
///
/// Os limites seguem o back-end: flashcards de 1 a 30, questões de 1 a 20.
Future<ConfigGeracao?> pedirGeracao(
  BuildContext context, {
  required String titulo,
  required String rotulo,
  required int maximo,
  int minimo = 1,
  int padrao = 10,
  bool comEstiloDeBanca = false,
}) {
  return mostrarFolhaInferior<ConfigGeracao>(
    context,
    builder: (_) => _FolhaQuantidade(
      titulo: titulo,
      rotulo: rotulo,
      minimo: minimo,
      maximo: maximo,
      padrao: padrao,
      comEstiloDeBanca: comEstiloDeBanca,
    ),
  );
}

class _FolhaQuantidade extends StatefulWidget {
  const _FolhaQuantidade({
    required this.titulo,
    required this.rotulo,
    required this.minimo,
    required this.maximo,
    required this.padrao,
    required this.comEstiloDeBanca,
  });

  final String titulo;
  final String rotulo;
  final int minimo;
  final int maximo;
  final int padrao;
  final bool comEstiloDeBanca;

  @override
  State<_FolhaQuantidade> createState() => _FolhaQuantidadeState();
}

class _FolhaQuantidadeState extends State<_FolhaQuantidade> {
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _quantidade = TextEditingController(
    text: '${widget.padrao}',
  );
  Dificuldade _dificuldade = Dificuldade.padrao;
  EstiloBanca _estilo = EstiloBanca.generico;

  int? get _valor => int.tryParse(_quantidade.text.trim());

  /// 5, 10, 20 e o máximo, sem repetir nem passar do limite.
  List<int> get _atalhos => {
    for (final n in [5, 10, 20])
      if (n >= widget.minimo && n < widget.maximo) n,
    widget.maximo,
  }.toList();

  @override
  void dispose() {
    _quantidade.dispose();
    super.dispose();
  }

  void _definir(int valor) {
    final limitado = valor.clamp(widget.minimo, widget.maximo);
    setState(() => _quantidade.text = '$limitado');
  }

  void _confirmar() {
    if (!_formulario.currentState!.validate()) return;
    Navigator.pop(
      context,
      ConfigGeracao(
        quantidade: int.parse(_quantidade.text.trim()),
        dificuldade: _dificuldade,
        estilo: widget.comEstiloDeBanca ? _estilo : EstiloBanca.generico,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final valor = _valor;

    // Rolável: com o estilo de banca e o teclado aberto, a folha pode passar
    // da altura da tela em celulares menores.
    return Form(
      key: _formulario,
      child: SingleChildScrollView(
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: c.ia,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(AppIcones.ia, color: c.noIa, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(widget.titulo, style: tema.textTheme.titleLarge),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              widget.rotulo,
              style: tema.textTheme.titleSmall?.copyWith(color: c.texto2),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: c.fundo,
                borderRadius: BorderRadius.circular(AppRaios.destaque),
              ),
              child: Row(
                children: [
                  _BotaoPasso(
                    icone: AppIcones.remover,
                    dica: 'Diminuir',
                    aoTocar: valor == null || valor <= widget.minimo
                        ? null
                        : () => _definir(valor - 1),
                  ),
                  Expanded(
                    child: TextFormField(
                      controller: _quantidade,
                      autofocus: true,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => setState(() {}),
                      onFieldSubmitted: (_) => _confirmar(),
                      validator: Validadores.quantidadeEntre(
                        widget.minimo,
                        widget.maximo,
                      ),
                      style: TextStyle(
                        fontFamily: AppFontes.titulos,
                        fontWeight: FontWeight.w800,
                        fontSize: 34,
                        color: c.tinta,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      decoration: const InputDecoration(
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        errorMaxLines: 2,
                      ),
                    ),
                  ),
                  _BotaoPasso(
                    icone: AppIcones.adicionar,
                    dica: 'Aumentar',
                    aoTocar: valor == null || valor >= widget.maximo
                        ? null
                        : () => _definir(valor + 1),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final (i, atalho) in _atalhos.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: BotaoOpcao(
                      rotulo: '$atalho',
                      selecionado: valor == atalho,
                      aoTocar: () => _definir(atalho),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'De ${widget.minimo} a ${widget.maximo}',
              style: tema.textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            Text(
              'Nível de dificuldade',
              style: tema.textTheme.titleSmall?.copyWith(color: c.texto2),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final (i, nivel) in Dificuldade.values.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: BotaoOpcao(
                      rotulo: nivel.rotulo,
                      selecionado: _dificuldade == nivel,
                      aoTocar: () => setState(() => _dificuldade = nivel),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Text(_dificuldade.descricao, style: tema.textTheme.bodySmall),
            if (widget.comEstiloDeBanca) ...[
              const SizedBox(height: 18),
              SecaoEstiloBanca(aoMudar: (estilo) => _estilo = estilo),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: BotaoPrincipal(
                    ia: true,
                    icone: AppIcones.ia,
                    texto: 'Gerar',
                    aoPressionar: _confirmar,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BotaoPasso extends StatelessWidget {
  const _BotaoPasso({
    required this.icone,
    required this.dica,
    required this.aoTocar,
  });

  final IconData icone;
  final String dica;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    return Tooltip(
      message: dica,
      child: Material(
        color: c.superficie,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: aoTocar,
          child: SizedBox.square(
            dimension: 52,
            child: Icon(icone, color: aoTocar == null ? c.bordaCampo : c.tinta),
          ),
        ),
      ),
    );
  }
}
