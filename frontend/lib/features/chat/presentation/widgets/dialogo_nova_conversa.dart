import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../materias/providers/materias_provider.dart';

/// Resultado do diálogo: o assunto escolhido (`null` = conversa sem assunto).
typedef NovaConversaEscolha = ({int? idAssunto});

/// Pergunta se a nova conversa fica ligada a um assunto.
///
/// Só conversas ligadas a um assunto **salvam** os questionários que a IA
/// gerar (e permitem abri-los depois). Devolve `null` se o aluno cancelar.
Future<NovaConversaEscolha?> escolherNovaConversa(BuildContext context) {
  return showDialog<NovaConversaEscolha>(
    context: context,
    builder: (_) => const _DialogoNovaConversa(),
  );
}

class _DialogoNovaConversa extends ConsumerStatefulWidget {
  const _DialogoNovaConversa();

  @override
  ConsumerState<_DialogoNovaConversa> createState() =>
      _DialogoNovaConversaState();
}

class _DialogoNovaConversaState extends ConsumerState<_DialogoNovaConversa> {
  int? _materiaId;
  int? _assuntoId;

  @override
  Widget build(BuildContext context) {
    final materias = ref.watch(listaMateriasProvider);

    return AlertDialog(
      title: const Text('Nova conversa'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ligue a conversa a um assunto para que os questionários '
                'gerados pela IA fiquem salvos nele e possam ser respondidos.',
              ),
              const SizedBox(height: 16),
              materias.when(
                loading: () => const LinearProgressIndicator(),
                error: (erro, _) => Text(ApiException.mensagemDe(erro)),
                data: (lista) => DropdownButtonFormField<int?>(
                  initialValue: _materiaId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Matéria',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Sem assunto'),
                    ),
                    for (final materia in lista)
                      DropdownMenuItem<int?>(
                        value: materia.id,
                        child: Text(materia.nome),
                      ),
                  ],
                  onChanged: (valor) => setState(() {
                    _materiaId = valor;
                    _assuntoId = null;
                  }),
                ),
              ),
              if (_materiaId != null) ...[
                const SizedBox(height: 12),
                _SeletorAssunto(
                  materiaId: _materiaId!,
                  selecionado: _assuntoId,
                  aoEscolher: (id) => setState(() => _assuntoId = id),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          // Escolheu uma matéria? Falta o assunto.
          onPressed: _materiaId != null && _assuntoId == null
              ? null
              : () => Navigator.pop<NovaConversaEscolha>(context, (
                  idAssunto: _assuntoId,
                )),
          child: const Text('Iniciar'),
        ),
      ],
    );
  }
}

class _SeletorAssunto extends ConsumerWidget {
  const _SeletorAssunto({
    required this.materiaId,
    required this.selecionado,
    required this.aoEscolher,
  });

  final int materiaId;
  final int? selecionado;
  final ValueChanged<int?> aoEscolher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assuntos = ref.watch(assuntosProvider(materiaId));
    return assuntos.when(
      loading: () => const LinearProgressIndicator(),
      error: (erro, _) => Text(ApiException.mensagemDe(erro)),
      data: (lista) {
        if (lista.isEmpty) {
          return const Text('Esta matéria ainda não tem assuntos.');
        }
        return DropdownButtonFormField<int>(
          // A chave refaz o campo ao trocar de matéria (limpa a seleção).
          key: ValueKey(materiaId),
          initialValue: selecionado,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Assunto',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final assunto in lista)
              DropdownMenuItem<int>(
                value: assunto.id,
                child: Text(assunto.nome),
              ),
          ],
          onChanged: aoEscolher,
        );
      },
    );
  }
}
