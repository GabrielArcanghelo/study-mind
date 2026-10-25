import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../core/utils/formatadores.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';
import '../../../../shared/widgets/icone_em_quadrado.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../data/models/metas.dart';
import '../../providers/metas_provider.dart';

/// Abre o diálogo de definir/editar metas, já preenchido com as atuais.
void abrirDialogoMetas(BuildContext context, ProgressoMetas metas) {
  showDialog<void>(
    context: context,
    builder: (_) => DialogoMetas(metas: metas),
  );
}

/// Duas metas opcionais, em minutos. Campo em branco = sem meta naquele
/// período (o back-end recebe `null` e remove a meta).
class DialogoMetas extends ConsumerStatefulWidget {
  const DialogoMetas({super.key, required this.metas});

  final ProgressoMetas metas;

  @override
  ConsumerState<DialogoMetas> createState() => _DialogoMetasState();
}

class _DialogoMetasState extends ConsumerState<DialogoMetas> {
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _diaria;
  late final TextEditingController _semanal;

  @override
  void initState() {
    super.initState();
    _diaria = TextEditingController(
      text: widget.metas.diaria.metaMinutos?.toString(),
    );
    _semanal = TextEditingController(
      text: widget.metas.semanal.metaMinutos?.toString(),
    );
  }

  @override
  void dispose() {
    _diaria.dispose();
    _semanal.dispose();
    super.dispose();
  }

  int? _ler(TextEditingController campo) => int.tryParse(campo.text.trim());

  Future<void> _salvar() async {
    if (!_formulario.currentState!.validate()) return;
    final salvou = await ref
        .read(metasControllerProvider.notifier)
        .salvar(diaria: _ler(_diaria), semanal: _ler(_semanal));
    if (salvou && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final envio = ref.watch(metasControllerProvider);
    final editando = widget.metas.temAlguma;

    final tema = Theme.of(context);
    return AlertDialog(
      title: Row(
        children: [
          const IconeEmQuadrado(
            icone: AppIcones.metas,
            tom: TomFuncao.sucesso,
            tamanho: 48,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              editando ? 'Editar metas' : 'Definir metas',
              style: tema.textTheme.headlineSmall,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formulario,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (envio.hasError) ...[
                AvisoErro(mensagem: ApiException.mensagemDe(envio.error!)),
                const SizedBox(height: 16),
              ],
              _CampoMeta(
                controlador: _diaria,
                rotulo: 'Meta diária (minutos)',
                icone: AppIcones.hoje,
                maximo: Validadores.limiteMetaDiaria,
                habilitado: !envio.isLoading,
                autofoco: true,
              ),
              const SizedBox(height: 16),
              _CampoMeta(
                controlador: _semanal,
                rotulo: 'Meta semanal (minutos)',
                icone: AppIcones.periodo,
                maximo: Validadores.limiteMetaSemanal,
                habilitado: !envio.isLoading,
                aoConfirmar: _salvar,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: envio.isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 48)),
          onPressed: envio.isLoading ? null : _salvar,
          child: envio.isLoading
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Salvar'),
        ),
      ],
    );
  }
}

class _CampoMeta extends StatelessWidget {
  const _CampoMeta({
    required this.controlador,
    required this.rotulo,
    required this.icone,
    required this.maximo,
    required this.habilitado,
    this.autofoco = false,
    this.aoConfirmar,
  });

  final TextEditingController controlador;
  final String rotulo;
  final IconData icone;
  final int maximo;
  final bool habilitado;
  final bool autofoco;
  final VoidCallback? aoConfirmar;

  @override
  Widget build(BuildContext context) {
    return CampoComRotulo(
      rotulo: rotulo,
      child: TextFormField(
        controller: controlador,
        autofocus: autofoco,
        enabled: habilitado,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        textInputAction: aoConfirmar == null
            ? TextInputAction.next
            : TextInputAction.done,
        onFieldSubmitted: aoConfirmar == null ? null : (_) => aoConfirmar!(),
        validator: Validadores.metaMinutos(maximo),
        style: Theme.of(context).textTheme.titleLarge,
        decoration: InputDecoration(
          prefixIcon: Icon(icone, size: 20),
          helperText:
              'De 1 a $maximo min (${Formatadores.minutos(maximo)}). '
              'Deixe em branco para não ter meta.',
          helperMaxLines: 2,
        ),
      ),
    );
  }
}
