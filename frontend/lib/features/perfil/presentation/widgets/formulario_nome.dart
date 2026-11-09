import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/utils/validadores.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../shared/widgets/aviso_sucesso.dart';
import '../../../../shared/widgets/botao_principal.dart';
import '../../../auth/data/models/usuario.dart';
import '../../providers/perfil_provider.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/campo_com_rotulo.dart';

/// "Dados pessoais": nome editável (mesma validação do cadastro) e e-mail
/// só para leitura.
class FormularioNome extends ConsumerStatefulWidget {
  const FormularioNome({super.key, required this.usuario});

  final Usuario usuario;

  @override
  ConsumerState<FormularioNome> createState() => _FormularioNomeState();
}

class _FormularioNomeState extends ConsumerState<FormularioNome> {
  final _formulario = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.usuario.nome);
  bool _salvo = false;

  @override
  void didUpdateWidget(FormularioNome anterior) {
    super.didUpdateWidget(anterior);
    // Nome mudou fora daqui (ex.: em outro aparelho, trazido pelo GET) e o
    // aluno não está editando: mostra o valor novo.
    final textoEraOAnterior = _nome.text.trim() == anterior.usuario.nome;
    if (widget.usuario.nome != anterior.usuario.nome && textoEraOAnterior) {
      _nome.text = widget.usuario.nome;
    }
  }

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  bool get _alterado => _nome.text.trim() != widget.usuario.nome;

  Future<void> _salvar() async {
    FocusScope.of(context).unfocus();
    if (!_formulario.currentState!.validate()) return;
    final salvou = await ref
        .read(salvarNomeControllerProvider.notifier)
        .salvar(_nome.text.trim());
    if (!mounted) return;
    setState(() => _salvo = salvou);
    if (salvou) _nome.text = _nome.text.trim();
  }

  @override
  Widget build(BuildContext context) {
    final envio = ref.watch(salvarNomeControllerProvider);
    final mostrarSalvo = _salvo && !_alterado && !envio.isLoading;

    return Form(
      key: _formulario,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Dados pessoais', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          CampoComRotulo(
            rotulo: 'Nome',
            child: TextFormField(
              controller: _nome,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              maxLength: Validadores.tamanhoMaximoNome,
              validator: Validadores.nome,
              onFieldSubmitted: (_) => _alterado ? _salvar() : null,
              // Reconstrói para habilitar o Salvar (só quando o nome mudou)
              // e esconder o "Nome atualizado." de uma edição anterior.
              onChanged: (_) => setState(() => _salvo = false),
              decoration: const InputDecoration(counterText: ''),
            ),
          ),
          const SizedBox(height: 16),
          CampoComRotulo(
            rotulo: 'E-mail',
            child: TextFormField(
              // A chave recria o campo quando o e-mail muda (initialValue
              // só é lido na primeira montagem).
              key: ValueKey(widget.usuario.email),
              initialValue: widget.usuario.email,
              enabled: false,
              // Desabilitado, mas legível (o cinza padrão fica claro demais).
              style: TextStyle(color: context.coresSM.textoSuave),
              decoration: InputDecoration(
                fillColor: context.coresSM.fundo,
                helperText: 'Para trocar, use "Alterar e-mail" abaixo.',
                helperMaxLines: 2,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (envio.hasError) ...[
            AvisoErro(mensagem: ApiException.mensagemDe(envio.error!)),
            const SizedBox(height: 16),
          ],
          if (mostrarSalvo) ...[
            const AvisoSucesso(mensagem: 'Nome atualizado.'),
            const SizedBox(height: 16),
          ],
          BotaoPrincipal(
            texto: 'Salvar nome',
            carregando: envio.isLoading,
            aoPressionar: _alterado ? _salvar : null,
          ),
        ],
      ),
    );
  }
}
