import '../../../../core/theme/cores_study_mind.dart';
import '../../../../core/theme/nivel_dominio.dart';
import '../../data/regras_sessao.dart';

/// Cores da etiqueta de cada situação da sessão (seção 2.5 do
/// `design/DESIGN.md`). Função pura: recebe as cores do tema por parâmetro,
/// então funciona no claro e no escuro e é fácil de testar.
///
/// "Atrasada" é laranja (ainda dá tempo); "Perdida" é coral (já passou).
CoresEtiqueta coresDaSituacao(SituacaoSessao situacao, CoresStudyMind cores) {
  return switch (situacao) {
    SituacaoSessao.agendada || SituacaoSessao.cancelada => CoresEtiqueta(
      fundo: cores.trilho,
      texto: cores.texto2,
    ),
    SituacaoSessao.horaDeComecar || SituacaoSessao.emAndamento => CoresEtiqueta(
      fundo: cores.primaria,
      texto: cores.noPrimaria,
    ),
    SituacaoSessao.atrasada ||
    SituacaoSessao.tempoEsgotado ||
    SituacaoSessao.limiteAtingido => CoresEtiqueta(
      fundo: cores.chamaSuave,
      texto: cores.atencaoTexto,
    ),
    SituacaoSessao.concluida => CoresEtiqueta(
      fundo: cores.sucessoSuave,
      texto: cores.sucessoForte,
    ),
    SituacaoSessao.perdida => CoresEtiqueta(
      fundo: cores.erroSuave,
      texto: cores.erroTexto,
    ),
  };
}
