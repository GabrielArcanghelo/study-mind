import 'package:flutter/material.dart';

/// Cores de uma matéria na tela: a cor (ponto, barra lateral, ícone), o tom
/// claro de fundo e a cor de texto sobre esse tom (contraste ≥ 4,5:1).
@immutable
class CoresMateria {
  const CoresMateria({
    required this.hex,
    required this.nome,
    required this.cor,
    required this.tomClaro,
    required this.texto,
  });

  /// Valor `#RRGGBB` gravado no back-end.
  final String hex;
  final String nome;
  final Color cor;
  final Color tomClaro;
  final Color texto;

  /// Versão para o tema escuro: o tom claro vira um véu da cor sobre o fundo
  /// escuro e o texto fica mais claro.
  CoresMateria paraTema(Brightness brilho) {
    if (brilho == Brightness.light) return this;
    return CoresMateria(
      hex: hex,
      nome: nome,
      cor: Color.lerp(cor, const Color(0xFFFFFFFF), 0.12)!,
      tomClaro: cor.withValues(alpha: 0.22),
      texto: Color.lerp(cor, const Color(0xFFFFFFFF), 0.55)!,
    );
  }
}

/// Paleta nova das matérias (seção 2.4 do `design/DESIGN.md`). Violeta não
/// entra: é reservado para a IA.
const paletaMaterias = [
  CoresMateria(
    hex: '#4263EB',
    nome: 'Azul',
    cor: Color(0xFF4263EB),
    tomClaro: Color(0xFFE8ECFD),
    texto: Color(0xFF324AB0),
  ),
  CoresMateria(
    hex: '#1098AD',
    nome: 'Ciano',
    cor: Color(0xFF1098AD),
    tomClaro: Color(0xFFE2F3F5),
    texto: Color(0xFF0C7282),
  ),
  CoresMateria(
    hex: '#2F9E44',
    nome: 'Verde',
    cor: Color(0xFF2F9E44),
    tomClaro: Color(0xFFE6F3E9),
    texto: Color(0xFF237633),
  ),
  CoresMateria(
    hex: '#74B816',
    nome: 'Lima',
    cor: Color(0xFF74B816),
    tomClaro: Color(0xFFEEF6E3),
    texto: Color(0xFF4B780E),
  ),
  CoresMateria(
    hex: '#F59F00',
    nome: 'Âmbar',
    cor: Color(0xFFF59F00),
    tomClaro: Color(0xFFFEF3E0),
    texto: Color(0xFF956100),
  ),
  CoresMateria(
    hex: '#E8590C',
    nome: 'Laranja',
    cor: Color(0xFFE8590C),
    tomClaro: Color(0xFFFCEBE2),
    texto: Color(0xFFAE4309),
  ),
  CoresMateria(
    hex: '#D6336C',
    nome: 'Rosa',
    cor: Color(0xFFD6336C),
    tomClaro: Color(0xFFFAE7ED),
    texto: Color(0xFFA02651),
  ),
  CoresMateria(
    hex: '#495057',
    nome: 'Grafite',
    cor: Color(0xFF495057),
    tomClaro: Color(0xFFE9EAEB),
    texto: Color(0xFF373C41),
  ),
];

/// Matéria sem cor (ou com valor inválido): neutra, no tom da primária.
const coresMateriaSemCor = CoresMateria(
  hex: '',
  nome: 'Sem cor',
  cor: Color(0xFF3346D3),
  tomClaro: Color(0xFFEEF0FD),
  texto: Color(0xFF24317F),
);

/// Matérias salvas com a paleta antiga continuam no banco como estão; só a
/// **exibição** troca para a cor equivalente da paleta nova.
const _conversaoPaletaAntiga = {
  '#E53935': '#D6336C', // vermelho → Rosa
  '#FB8C00': '#E8590C', // laranja → Laranja
  '#FDD835': '#F59F00', // amarelo → Âmbar
  '#43A047': '#2F9E44', // verde → Verde
  '#00ACC1': '#1098AD', // ciano → Ciano
  '#1E88E5': '#4263EB', // azul → Azul
  '#5E35B1': '#495057', // roxo → Grafite (roxo é da IA)
  '#D81B60': '#D6336C', // pink → Rosa
};

/// Atalho: `context.coresMateria(materia.cor)`, já ajustado ao tema atual.
extension CoresMateriaDoContexto on BuildContext {
  CoresMateria coresMateria(String? hex) =>
      coresDaMateria(hex).paraTema(Theme.of(this).brightness);
}

final _formatoHex = RegExp(r'^#[0-9a-fA-F]{6}$');

/// Cores de exibição para o `#RRGGBB` gravado. Função pura e testável.
///
/// - cor da paleta nova → ela mesma;
/// - cor da paleta antiga → a equivalente da nova;
/// - outra cor válida → a própria cor, com tom claro e texto derivados;
/// - vazio/inválido → [coresMateriaSemCor].
CoresMateria coresDaMateria(String? hex) {
  if (hex == null || !_formatoHex.hasMatch(hex)) return coresMateriaSemCor;
  final maiusculo = hex.toUpperCase();
  final alvo = _conversaoPaletaAntiga[maiusculo] ?? maiusculo;
  for (final cores in paletaMaterias) {
    if (cores.hex == alvo) return cores;
  }
  final cor = Color(int.parse('FF${maiusculo.substring(1)}', radix: 16));
  return CoresMateria(
    hex: maiusculo,
    nome: 'Personalizada',
    cor: cor,
    tomClaro: Color.alphaBlend(
      cor.withValues(alpha: 0.12),
      const Color(0xFFFFFFFF),
    ),
    texto: Color.lerp(cor, const Color(0xFF000000), 0.3)!,
  );
}
