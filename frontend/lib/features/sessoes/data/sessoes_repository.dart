import '../../../core/api/api_client.dart';
import '../../../core/utils/datas.dart';
import 'models/contexto_estudar_agora.dart';
import 'models/pagina_historico.dart';
import 'models/sessao.dart';

/// Tamanho da página do histórico (o back-end aceita de 1 a 50).
const limiteDoHistorico = 20;

/// Único ponto que chama as rotas `/sessoes`.
///
/// Não captura erros: a [ApiException] sobe até o provider, que a repassa
/// para a tela.
class SessoesRepository {
  SessoesRepository(this._api);

  final ApiClient _api;

  /// `GET /sessoes`, ordenado por início. [de] filtra por `inicio_previsto`.
  Future<List<Sessao>> listar({DateTime? de, StatusSessao? status}) async {
    final dados = await _api.get(
      '/sessoes',
      parametros: {
        if (de != null) 'de': Datas.paraApi(de),
        if (status != null) 'status': status.paraApi,
      },
    ) as List<dynamic>;
    return dados
        .map((item) => Sessao.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// `GET /sessoes/historico`: sessões passadas filtradas e paginadas.
  /// [de] é inclusivo e [ate] exclusivo. O resumo (`total`, tempo) vem do
  /// servidor e cobre todo o filtro.
  Future<PaginaHistorico> historico({
    int? idMateria,
    StatusSessao? status,
    DateTime? de,
    DateTime? ate,
    int limite = limiteDoHistorico,
    int offset = 0,
  }) async {
    final dados = await _api.get(
      '/sessoes/historico',
      parametros: {
        'id_materia': ?idMateria,
        if (status != null) 'status': status.paraApi,
        if (de != null) 'de': Datas.paraApi(de),
        if (ate != null) 'ate': Datas.paraApi(ate),
        'limite': limite,
        'offset': offset,
      },
    ) as Map<String, dynamic>;
    return PaginaHistorico.fromJson(dados);
  }

  Future<Sessao> buscar(int id) async =>
      Sessao.fromJson(await _api.get('/sessoes/$id') as Map<String, dynamic>);

  /// Cria uma sessão pendente. O tipo não é enviado: o back-end usa `livre`.
  Future<Sessao> criar({
    required String titulo,
    required int idAssunto,
    required DateTime inicio,
    required DateTime fim,
  }) async {
    final dados = await _api.post(
      '/sessoes',
      dados: {
        'titulo': titulo.trim(),
        'id_assunto': idAssunto,
        'inicio_previsto': Datas.paraApi(inicio),
        'fim_previsto': Datas.paraApi(fim),
      },
    ) as Map<String, dynamic>;
    return Sessao.fromJson(dados);
  }

  /// `GET /sessoes/estudar-agora`: assunto sugerido e sessão em andamento.
  Future<ContextoEstudarAgora> contextoEstudarAgora() async =>
      ContextoEstudarAgora.fromJson(
        await _api.get('/sessoes/estudar-agora') as Map<String, dynamic>,
      );

  /// `POST /sessoes/estudar-agora`: cria a sessão já em andamento.
  Future<Sessao> estudarAgora(int idAssunto) async => Sessao.fromJson(
    await _api.post('/sessoes/estudar-agora', dados: {'id_assunto': idAssunto})
        as Map<String, dynamic>,
  );

  Future<Sessao> iniciar(int id) => _acao(id, 'iniciar');

  Future<Sessao> concluir(int id) => _acao(id, 'concluir');

  Future<Sessao> cancelar(int id) => _acao(id, 'cancelar');

  Future<Sessao> _acao(int id, String acao) async => Sessao.fromJson(
    await _api.post('/sessoes/$id/$acao') as Map<String, dynamic>,
  );
}
