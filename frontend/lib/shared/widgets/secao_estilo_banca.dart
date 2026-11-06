import 'package:flutter/material.dart';

import '../../core/theme/app_icones.dart';
import '../../core/theme/cores_study_mind.dart';
import '../../core/utils/banca.dart';
import '../../core/utils/validadores.dart';
import 'botao_opcao.dart';

/// Seção "Estilo de banca (opcional)" da folha de gerar questionário.
///
/// - Nenhuma: questionário genérico (4 alternativas).
/// - Banca da lista: o formato é o dela (definido pelo back-end).
/// - Outra: o aluno digita só o nome (sem ano) e escolhe o formato; em
///   branco, volta a ser genérico.
///
/// O campo de texto fica dentro do `Form` da folha, então o validador roda
/// junto com o da quantidade ao tocar em "Gerar".
class SecaoEstiloBanca extends StatefulWidget {
  const SecaoEstiloBanca({super.key, required this.aoMudar});

  final ValueChanged<EstiloBanca> aoMudar;

  @override
  State<SecaoEstiloBanca> createState() => _SecaoEstiloBancaState();
}

class _SecaoEstiloBancaState extends State<SecaoEstiloBanca> {
  final _nomeOutra = TextEditingController();
  OpcaoBanca _opcao = OpcaoBanca.nenhuma;
  FormatoAlternativas _formatoOutra = FormatoAlternativas.padraoOutraBanca;

  String get _nomeDigitado => _nomeOutra.text.trim();

  EstiloBanca get _estilo {
    if (_opcao == OpcaoBanca.outra) {
      return _nomeDigitado.isEmpty
          ? EstiloBanca.generico
          : EstiloBanca(banca: _nomeDigitado, formato: _formatoOutra);
    }
    final nome = _opcao.nomeApi;
    return nome == null ? EstiloBanca.generico : EstiloBanca(banca: nome);
  }

  String get _descricao {
    final estilo = _estilo;
    if (estilo.ehGenerico) {
      return 'Questões genéricas, com 4 alternativas (A–D).';
    }
    final formato = _opcao.formato ?? _formatoOutra;
    final nome = _opcao == OpcaoBanca.outra ? '"${estilo.banca}"' : _opcao.rotulo;
    return 'Questões no estilo $nome, com ${formato.descricao}.';
  }

  @override
  void dispose() {
    _nomeOutra.dispose();
    super.dispose();
  }

  void _atualizar(VoidCallback mudanca) {
    setState(mudanca);
    widget.aoMudar(_estilo);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    final outra = _opcao == OpcaoBanca.outra;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Estilo de banca (opcional)',
          style: tema.textTheme.titleSmall?.copyWith(color: c.texto2),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<OpcaoBanca>(
          initialValue: _opcao,
          isExpanded: true,
          icon: const Icon(AppIcones.expandir, size: 20),
          items: [
            for (final opcao in OpcaoBanca.values)
              DropdownMenuItem(value: opcao, child: Text(opcao.rotulo)),
          ],
          onChanged: (valor) {
            if (valor != null) _atualizar(() => _opcao = valor);
          },
        ),
        if (outra) ...[
          const SizedBox(height: 12),
          TextFormField(
            controller: _nomeOutra,
            maxLength: Validadores.tamanhoMaximoBanca,
            textInputAction: TextInputAction.done,
            validator: Validadores.nomeDaBanca,
            onChanged: (_) => _atualizar(() {}),
            decoration: const InputDecoration(
              labelText: 'Nome da banca',
              hintText: 'Ex.: IBFC',
              helperText:
                  'Digite só o nome da banca, sem ano ou edição '
                  '(ex.: IBFC, e não IBFC 2019). Em branco, o questionário '
                  'é genérico.',
              helperMaxLines: 3,
              errorMaxLines: 2,
            ),
          ),
          if (_nomeDigitado.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Formato das alternativas',
              style: tema.textTheme.titleSmall?.copyWith(color: c.texto2),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final (i, formato) in FormatoAlternativas.values.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: BotaoOpcao(
                      rotulo: formato.rotulo,
                      selecionado: _formatoOutra == formato,
                      aoTocar: () => _atualizar(() => _formatoOutra = formato),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
        const SizedBox(height: 10),
        Text(_descricao, style: tema.textTheme.bodySmall),
      ],
    );
  }
}
