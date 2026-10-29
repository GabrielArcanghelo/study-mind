import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/theme/app_icones.dart';
import '../../../../shared/widgets/carregando_ia.dart';
import '../../../../shared/widgets/erro_ia.dart';
import '../../../../shared/widgets/icone_em_quadrado.dart';
import '../../data/models/sugestao_assunto.dart';
import '../../providers/importar_pdf_provider.dart';
import 'folha_revisar_assuntos_pdf.dart';

/// Mesmo limite do back-end (`TAMANHO_MAXIMO_PDF`). Conferir antes evita
/// enviar 10 MB à toa: o servidor de desenvolvimento pode até fechar a
/// conexão no 413, e o aluno veria "erro de conexão" em vez do motivo.
const tamanhoMaximoPdf = 10 * 1024 * 1024;
const _mensagemPdfGrande = 'O arquivo deve ter no máximo 10 MB.';

/// Fluxo completo do PDF → assuntos (Bloco 17):
/// aviso de privacidade → escolher o PDF → "Lendo seu PDF…" → revisão.
///
/// Quem chama precisa observar [sugerirAssuntosPdfControllerProvider]
/// (`ref.watch`), para o provider não ser descartado durante a leitura.
Future<void> importarAssuntosDePdf(
  BuildContext context,
  WidgetRef ref, {
  required int materiaId,
  required Iterable<String> nomesExistentes,
}) async {
  if (!await _confirmarEnvio(context) || !context.mounted) return;

  final PlatformFile? arquivo;
  try {
    arquivo = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
  } on Object {
    if (context.mounted) _avisar(context, 'Não foi possível abrir o arquivo.');
    return;
  }
  if (arquivo == null || !context.mounted) return; // o aluno desistiu

  final tamanho = arquivo.lengthSync() ?? await arquivo.length();
  if (!context.mounted) return;
  if (tamanho != null && tamanho > tamanhoMaximoPdf) {
    await _avisarPdfRecusado(
      context,
      const ApiException(_mensagemPdfGrande, statusCode: 413),
    );
    return;
  }
  final bytes = await arquivo.readAsBytes();
  if (!context.mounted) return;

  final sugestoes = await _lerPdf(
    context,
    ref,
    materiaId: materiaId,
    bytes: bytes,
    nomeArquivo: arquivo.name,
  );
  if (sugestoes == null || !context.mounted) return;

  final criados = await abrirRevisaoDeAssuntos(
    context,
    materiaId: materiaId,
    sugestoes: sugestoes,
    nomesExistentes: nomesExistentes,
  );
  if (criados != null && context.mounted) {
    _avisar(
      context,
      criados == 1 ? '1 assunto criado.' : '$criados assuntos criados.',
    );
  }
}

/// Envia o PDF com o diálogo de carregamento. Falhas passageiras (IA fora,
/// rede) oferecem "Tentar novamente"; um PDF recusado mostra o motivo.
Future<List<SugestaoAssunto>?> _lerPdf(
  BuildContext context,
  WidgetRef ref, {
  required int materiaId,
  required List<int> bytes,
  required String nomeArquivo,
}) async {
  final controller = ref.read(sugerirAssuntosPdfControllerProvider.notifier);
  while (true) {
    if (!context.mounted) return null;
    final sugestoes = await executarComCarregandoIa(
      context,
      () => controller.sugerir(
        materiaId: materiaId,
        bytes: bytes,
        nomeArquivo: nomeArquivo,
      ),
      titulo: 'Lendo seu PDF…',
      mensagem: 'Isso pode levar até dois minutos. Não feche esta tela.',
    );
    if (sugestoes != null || !context.mounted) return sugestoes;

    final erro =
        ref.read(sugerirAssuntosPdfControllerProvider).error ??
        StateError('Leitura interrompida');
    if (erro is ApiException && erro.falhaPassageira) {
      final tentar = await perguntarTentarNovamente(
        context,
        erro,
        titulo: 'Não foi possível ler o PDF',
      );
      if (!tentar) return null;
      continue;
    }
    await _avisarPdfRecusado(context, erro);
    return null;
  }
}

/// Avisa, ANTES de escolher o arquivo, para onde o PDF vai.
Future<bool> _confirmarEnvio(BuildContext context) async {
  final confirmou = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const IconeEmQuadrado(
        icone: AppIcones.importarPdf,
        tom: TomFuncao.ia,
        tamanho: 52,
      ),
      title: const Text('Importar assuntos de um PDF'),
      content: const Text(
        'A IA lê o PDF e sugere assuntos para esta matéria. Você revisa a '
        'lista antes de salvar.\n\n'
        'O arquivo será enviado a um serviço de IA externo (Google Gemini) '
        'só para essa leitura e não será guardado. Evite PDFs com dados '
        'pessoais. Limite: 10 MB.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(96, 48)),
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(AppIcones.importarPdf, size: 18),
          label: const Text('Escolher PDF'),
        ),
      ],
    ),
  );
  return confirmou ?? false;
}

/// Motivo de um PDF recusado (não é PDF, grande, com senha, sem assuntos)
/// ou do limite diário. Tentar de novo não mudaria nada, então só "Entendi".
Future<void> _avisarPdfRecusado(BuildContext context, Object erro) {
  final limite = erro is ApiException && erro.limiteDiarioAtingido;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: IconeEmQuadrado(
        icone: limite ? AppIcones.bloqueado : AppIcones.alerta,
        tom: limite ? TomFuncao.chama : TomFuncao.erro,
        tamanho: 52,
      ),
      title: Text(
        limite ? 'Limite diário atingido' : 'Não foi possível usar este PDF',
      ),
      content: Text(ApiException.mensagemDe(erro)),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(96, 48)),
          onPressed: () => Navigator.pop(context),
          child: const Text('Entendi'),
        ),
      ],
    ),
  );
}

void _avisar(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(mensagem)));
}
