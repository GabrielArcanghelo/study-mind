import 'package:flutter/material.dart';

import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/logo_study_mind.dart';

/// Logo, título e subtítulo no topo das telas de cadastro (alinhados à
/// esquerda, sobre o fundo da tela).
class CabecalhoAuth extends StatelessWidget {
  const CabecalhoAuth({
    super.key,
    required this.titulo,
    required this.subtitulo,
    this.topo,
  });

  final String titulo;
  final String subtitulo;

  /// Substitui o logo (ex.: ícone de e-mail na recuperação de senha).
  final Widget? topo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = context.coresSM;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        topo ??
            LogoStudyMind(tamanho: 48, fundo: c.primaria, traco: c.noPrimaria),
        const SizedBox(height: 20),
        Semantics(
          header: true,
          child: Text(
            titulo,
            style: tema.textTheme.headlineMedium?.copyWith(fontSize: 28),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitulo,
          style: tema.textTheme.bodyLarge?.copyWith(
            color: c.textoSuave,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

/// Topo azul do login: logo branco, frase de efeito e subtítulo. Os cantos
/// de baixo são arredondados e o cartão do formulário fica sobreposto.
class CabecalhoAuthAzul extends StatelessWidget {
  const CabecalhoAuthAzul({
    super.key,
    required this.titulo,
    required this.subtitulo,
  });

  final String titulo;
  final String subtitulo;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final topo = MediaQuery.paddingOf(context).top;
    return Container(
      decoration: BoxDecoration(
        color: c.primaria,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(32),
        ),
      ),
      padding: EdgeInsets.fromLTRB(28, 40 + topo, 28, 72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LogoStudyMind(tamanho: 56, fundo: c.noPrimaria, traco: c.primaria),
          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: Text(
              titulo,
              style: TextStyle(
                fontFamily: AppFontes.titulos,
                fontWeight: FontWeight.w800,
                fontSize: 30,
                height: 1.15,
                letterSpacing: -0.6,
                color: c.noPrimaria,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitulo,
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: c.noPrimaria.withValues(alpha: 0.88),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cartão branco que agrupa os campos dos formulários de autenticação.
class CartaoFormularioAuth extends StatelessWidget {
  const CartaoFormularioAuth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: c.superficie,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.borda),
      ),
      child: child,
    );
  }
}

/// "Não tem conta? **Cadastre-se**": texto com o link em azul 700.
class LinkAuth extends StatelessWidget {
  const LinkAuth({
    super.key,
    required this.pergunta,
    required this.acao,
    required this.aoTocar,
  });

  final String pergunta;
  final String acao;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final estilo = Theme.of(context).textTheme.bodyMedium;
    return Center(
      child: TextButton(
        onPressed: aoTocar,
        child: Text.rich(
          TextSpan(
            text: pergunta,
            style: estilo?.copyWith(color: c.texto2),
            children: [
              TextSpan(
                text: acao,
                style: estilo?.copyWith(
                  color: c.primaria,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
