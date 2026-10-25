import 'package:flutter/material.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../shared/widgets/aviso_erro.dart';
import '../../../../core/theme/app_icones.dart';

/// Falha ao enviar uma mensagem, com "Tentar novamente".
///
/// No 502 mostra a mensagem própria e amigável (nunca o `erro` cru do
/// back-end). A falha não desloga o aluno.
class ErroEnvio extends StatelessWidget {
  const ErroEnvio({
    super.key,
    required this.erro,
    required this.aoTentarNovamente,
  });

  final Object erro;
  final VoidCallback aoTentarNovamente;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AvisoErro(mensagem: ApiException.mensagemParaIa(erro)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: aoTentarNovamente,
            icon: const Icon(AppIcones.atualizar, size: 18),
            label: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }
}
