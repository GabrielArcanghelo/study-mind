import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import 'carregando.dart';
import 'mensagem_erro.dart';

/// Lista alimentada por um `AsyncValue`, com os três estados tratados:
/// carregando, erro (com "Tentar novamente") e dados — e, para dados sem
/// itens, o widget [vazio].
///
/// Com itens, a lista suporta "puxar para atualizar" e limita a largura
/// para não esticar em telas largas (navegador).
class ListaAssincrona<T> extends StatelessWidget {
  const ListaAssincrona({
    super.key,
    required this.valor,
    required this.aoRecarregar,
    required this.vazio,
    required this.itemBuilder,
    this.larguraMaxima = 720,
  });

  final AsyncValue<List<T>> valor;
  final Future<void> Function() aoRecarregar;
  final Widget vazio;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final double larguraMaxima;

  @override
  Widget build(BuildContext context) {
    return valor.when(
      // Mantém a lista visível enquanto recarrega após criar/editar/excluir.
      skipLoadingOnReload: true,
      loading: () => const Carregando(),
      error: (erro, _) => MensagemErro(
        mensagem: ApiException.mensagemDe(erro),
        aoTentarNovamente: aoRecarregar,
      ),
      data: (itens) {
        if (itens.isEmpty) return vazio;
        return RefreshIndicator(
          onRefresh: aoRecarregar,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: larguraMaxima),
              child: ListView.separated(
                // Permite puxar para atualizar mesmo com poucos itens.
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: itens.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, indice) =>
                    itemBuilder(context, itens[indice]),
              ),
            ),
          ),
        );
      },
    );
  }
}
