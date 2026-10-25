import 'package:flutter/material.dart';

import '../../core/theme/cores_study_mind.dart';

/// Tipo do aviso inline (seção 6 do design).
enum TipoAviso { info, atencao, erro, sucesso, ia }

/// Caixa de aviso dentro de uma tela: raio 16, padding 14, fundo no tom
/// suave da cor e ícone na cor forte. Sempre com texto (cor nunca sozinha).
class AvisoInline extends StatelessWidget {
  const AvisoInline({
    super.key,
    required this.mensagem,
    required this.tipo,
    required this.icone,
    this.titulo,
    this.acao,
  });

  final String mensagem;
  final TipoAviso tipo;
  final IconData icone;
  final String? titulo;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final (fundo, iconeCor, texto) = switch (tipo) {
      TipoAviso.info => (c.primariaSuave, c.primaria, c.primariaTextoSuave),
      TipoAviso.atencao => (c.chamaSuave, c.chama, c.chamaTexto),
      TipoAviso.erro => (c.erroSuave, c.erroTexto, c.erroTexto),
      TipoAviso.sucesso => (c.sucessoSuave, c.sucessoTexto, c.sucessoForte),
      TipoAviso.ia => (c.iaSuave, c.ia, c.iaTexto),
    };
    final tema = Theme.of(context).textTheme;
    final titulo = this.titulo;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icone, color: iconeCor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (titulo != null) ...[
                  Text(
                    titulo,
                    style: tema.titleSmall?.copyWith(
                      color: texto,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  mensagem,
                  style: tema.bodyMedium?.copyWith(color: texto),
                ),
                if (acao != null) ...[const SizedBox(height: 8), acao!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
