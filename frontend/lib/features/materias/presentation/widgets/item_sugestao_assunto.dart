import 'package:flutter/material.dart';

import '../../../../core/theme/app_icones.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/nivel_dominio.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';
import '../../../../shared/widgets/etiqueta_status.dart';
import '../../data/models/sugestao_assunto.dart';

/// Sugestão da IA como cartão com caixa de seleção; o marcado fica azul,
/// como na folha "Estudar agora". Um nome que já existe na matéria mostra a
/// etiqueta "Já existe" e não pode ser marcado até ser editado.
class ItemSugestaoAssunto extends StatelessWidget {
  const ItemSugestaoAssunto({
    super.key,
    required this.sugestao,
    required this.marcado,
    required this.habilitado,
    required this.aoAlternar,
    required this.aoEditar,
  });

  final SugestaoAssunto sugestao;
  final bool marcado;
  final bool habilitado;
  final VoidCallback aoAlternar;
  final VoidCallback aoEditar;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final tema = Theme.of(context).textTheme;
    final raio = BorderRadius.circular(AppRaios.cartao);
    final jaExiste = sugestao.jaExiste;
    final descricao = sugestao.descricao;

    return Semantics(
      checked: marcado,
      enabled: habilitado && !jaExiste,
      child: Material(
        color: marcado ? c.primariaSuave : c.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: raio,
          side: BorderSide(
            color: marcado ? c.primaria : c.borda,
            width: marcado ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: raio,
          onTap: habilitado && !jaExiste ? aoAlternar : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    marcado ? AppIcones.caixaMarcada : AppIcones.caixaVazia,
                    size: 22,
                    color: marcado
                        ? c.primaria
                        : jaExiste
                        ? c.borda
                        : c.textoSuave,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sugestao.nome,
                        style: tema.bodyLarge?.copyWith(
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (descricao != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          descricao,
                          style: tema.bodyMedium?.copyWith(color: c.textoSuave),
                        ),
                      ],
                      if (jaExiste) ...[
                        const SizedBox(height: 8),
                        EtiquetaStatus(
                          texto: 'Já existe',
                          icone: AppIcones.alerta,
                          cores: CoresEtiqueta(
                            fundo: c.chamaSuave,
                            texto: c.chamaTexto,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Edite o nome para criar mesmo assim.',
                          style: tema.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Editar',
                  onPressed: habilitado ? aoEditar : null,
                  icon: Icon(AppIcones.editar, size: 20, color: c.textoSuave),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Diálogo para editar nome e descrição de uma sugestão (nada é salvo aqui:
/// a revisão guarda o resultado até o aluno tocar em "Criar").
Future<SugestaoAssunto?> editarSugestao(
  BuildContext context,
  SugestaoAssunto sugestao,
) {
  return showDialog<SugestaoAssunto>(
    context: context,
    builder: (_) => _DialogoEditarSugestao(sugestao: sugestao),
  );
}

class _DialogoEditarSugestao extends StatefulWidget {
  const _DialogoEditarSugestao({required this.sugestao});

  final SugestaoAssunto sugestao;

  @override
  State<_DialogoEditarSugestao> createState() => _DialogoEditarSugestaoState();
}

class _DialogoEditarSugestaoState extends State<_DialogoEditarSugestao> {
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _nome;
  late final TextEditingController _descricao;

  @override
  void initState() {
    super.initState();
    _nome = TextEditingController(text: widget.sugestao.nome);
    _descricao = TextEditingController(text: widget.sugestao.descricao);
  }

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    super.dispose();
  }

  void _salvar() {
    if (!_formulario.currentState!.validate()) return;
    final descricao = _descricao.text.trim();
    Navigator.pop(
      context,
      SugestaoAssunto(
        nome: _nome.text.trim(),
        descricao: descricao.isEmpty ? null : descricao,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Editar sugestão',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formulario,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CampoComRotulo(
                rotulo: 'Nome do assunto',
                child: TextFormField(
                  controller: _nome,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  validator: Validadores.nomeAssunto,
                ),
              ),
              const SizedBox(height: 16),
              CampoComRotulo(
                rotulo: 'Descrição (opcional)',
                child: TextFormField(
                  controller: _descricao,
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ),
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
          style: FilledButton.styleFrom(minimumSize: const Size(88, 48)),
          onPressed: _salvar,
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
