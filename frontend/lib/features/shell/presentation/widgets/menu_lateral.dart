import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../../../core/theme/app_medidas.dart';
import '../../../../core/theme/cores_study_mind.dart';
import '../../../../shared/widgets/logo_study_mind.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../perfil/presentation/widgets/avatar_usuario.dart';
import 'barra_navegacao.dart';

/// Menu lateral das telas largas (≥ 600 px): logo no topo, itens de 48 px
/// com raio 14 (ativo em `primariaSuave`) e o cartão do perfil no rodapé.
/// Substitui o `NavigationRail`.
///
/// Em telas de pouca altura (ex.: celular na horizontal), o conteúdo passa a
/// rolar verticalmente em vez de estourar o espaço (`RenderFlex overflow`).
class MenuLateral extends StatelessWidget {
  const MenuLateral({
    super.key,
    required this.destinos,
    required this.indiceAtual,
    required this.aoSelecionar,
  });

  final List<DestinoNavegacao> destinos;
  final int indiceAtual;
  final ValueChanged<int> aoSelecionar;

  static const largura = 232.0;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    // Em celulares na horizontal, o furo da câmera frontal adiciona recuo à
    // esquerda no SafeArea; somamos esse recuo para manter os 232 px úteis.
    final recuoEsquerdo = MediaQuery.paddingOf(context).left;
    return Container(
      width: largura + recuoEsquerdo,
      decoration: BoxDecoration(
        color: c.superficie,
        border: Border(right: BorderSide(color: c.borda)),
      ),
      child: SafeArea(
        right: false,
        child: LayoutBuilder(
          builder: (context, restricoes) {
            final compacta = restricoes.maxHeight < 420;
            final paddingVertical = compacta ? 12.0 : 24.0;
            final espacoLogo = compacta ? 12.0 : 20.0;
            final alturaMinima = (restricoes.maxHeight - paddingVertical * 2)
                .clamp(0.0, double.infinity);

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                paddingVertical,
                16,
                paddingVertical,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: alturaMinima),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(8, 0, 8, espacoLogo),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: MarcaStudyMind(
                              fundoLogo: c.primaria,
                              tracoLogo: c.noPrimaria,
                              corTexto: c.tinta,
                            ),
                          ),
                        ),
                        for (var i = 0; i < destinos.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: _ItemMenu(
                              destino: destinos[i],
                              ativo: i == indiceAtual,
                              aoTocar: () => aoSelecionar(i),
                            ),
                          ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: _CartaoPerfil(),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ItemMenu extends StatelessWidget {
  const _ItemMenu({
    required this.destino,
    required this.ativo,
    required this.aoTocar,
  });

  final DestinoNavegacao destino;
  final bool ativo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.coresSM;
    final corTexto = ativo ? c.primariaTextoSuave : c.texto2;
    final corIcone = destino.ia
        ? c.ia
        : (ativo ? c.primariaTextoSuave : c.texto2);
    final raio = BorderRadius.circular(AppRaios.campo);
    return Semantics(
      selected: ativo,
      button: true,
      child: Material(
        color: ativo ? c.primariaSuave : c.superficie,
        borderRadius: raio,
        child: InkWell(
          borderRadius: raio,
          onTap: aoTocar,
          child: SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Icon(destino.icone, size: 20, color: corIcone),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      destino.rotulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: ativo ? FontWeight.w700 : FontWeight.w500,
                        color: corTexto,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CartaoPerfil extends ConsumerWidget {
  const _CartaoPerfil();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.coresSM;
    final tema = Theme.of(context).textTheme;
    final estado = ref.watch(authProvider);
    final nome = estado is AuthAutenticado ? estado.usuario.nome : '';
    final raio = BorderRadius.circular(16);
    return Material(
      color: c.fundo,
      borderRadius: raio,
      child: InkWell(
        borderRadius: raio,
        onTap: () => context.push(Rotas.perfil),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const AvatarUsuario(tamanho: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tema.titleSmall,
                    ),
                    Text(
                      'Ver perfil',
                      style: tema.bodySmall?.copyWith(color: c.primaria),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
