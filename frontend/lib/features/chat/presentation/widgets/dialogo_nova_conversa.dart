import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';
import '../../../../shared/widgets/folha_inferior.dart';
import '../../../materias/providers/materias_provider.dart';

/// Resultado do diálogo: o assunto escolhido (`null` = conversa sem assunto).
typedef NovaConversaEscolha = ({int? idAssunto});

/// Pergunta se a nova conversa fica ligada a um assunto.
///
/// Só conversas ligadas a um assunto **salvam** os questionários que a IA
/// gerar (e permitem abri-los depois). Devolve `null` se o aluno cancelar.
Future<NovaConversaEscolha?> escolherNovaConversa(BuildContext context) {
  return mostrarFolhaInferior<NovaConversaEscolha>(
    context,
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

    final tema = Theme.of(context);
    final c = context.coresSM;
    // Escolheu uma matéria? Falta o assunto.
    final podeIniciar = _materiaId == null || _assuntoId != null;

    return SingleChildScrollView(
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
                child: Icon(AppIcones.assistente, color: c.noIa, size: 24),
              ),
              const SizedBox(width: 14),
              Text('Nova conversa', style: tema.textTheme.headlineSmall),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Ligue a conversa a um assunto para que os questionários '
            'gerados pela IA fiquem salvos nele e possam ser respondidos.',
            style: tema.textTheme.bodyMedium?.copyWith(color: c.texto2),
          ),
          const SizedBox(height: 18),
          CampoComRotulo(
            rotulo: 'Matéria',
            child: materias.when(
              loading: () => const LinearProgressIndicator(),
              error: (erro, _) => Text(ApiException.mensagemDe(erro)),
              data: (lista) => DropdownButtonFormField<int?>(
                initialValue: _materiaId,
                isExpanded: true,
                icon: const Icon(AppIcones.expandir, size: 20),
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
          ),
          if (_materiaId != null) ...[
            const SizedBox(height: 16),
            CampoComRotulo(
              rotulo: 'Assunto',
              child: _SeletorAssunto(
                materiaId: _materiaId!,
                selecionado: _assuntoId,
                aoEscolher: (id) => setState(() => _assuntoId = id),
              ),
            ),
          ],
          const SizedBox(height: 22),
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
                  texto: 'Iniciar',
                  aoPressionar: podeIniciar
                      ? () => Navigator.pop<NovaConversaEscolha>(context, (
                          idAssunto: _assuntoId,
                        ))
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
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
          icon: const Icon(AppIcones.expandir, size: 20),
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
