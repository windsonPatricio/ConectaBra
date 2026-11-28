import '../../../core/network/api_client.dart';

import '../domain/categoria_servico.dart';
import '../domain/profissional_publico.dart';

import '../domain/profissional_publico_detalhe.dart';

class BuscaProfissionaisService {
  BuscaProfissionaisService({
    ApiClient? apiClient,
  }) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  // Busca profissionais com filtros e paginação.
  Future<PaginaProfissionais> buscar({
    String? municipio,
    String? uf,
    String? categoria,
    int pagina = 0,
    int tamanho = 10,
  }) async {
    if (pagina < 0) {
      throw ArgumentError('A página não pode ser negativa.');
    }

    if (tamanho < 1 || tamanho > 50) {
      throw ArgumentError('Tamanho de página inválido.');
    }

    final parametros = <String, String>{
      'pagina': pagina.toString(),
      'tamanho': tamanho.toString(),
    };

    if (municipio != null && municipio.trim().isNotEmpty) {
      parametros['municipio'] = municipio.trim();
    }

    if (uf != null && uf.trim().isNotEmpty) {
      parametros['uf'] = uf.trim().toUpperCase();
    }

    if (categoria != null && categoria.trim().isNotEmpty) {
      parametros['categoria'] = categoria.trim();
    }

    final query = Uri(queryParameters: parametros).query;

    final resposta = await _apiClient.get(
      'profissionais?$query',
    );

    if (resposta is! Map) {
      throw const FormatException(
        'Resposta inválida ao buscar profissionais.',
      );
    }

    return PaginaProfissionais.fromJson(
      Map<String, dynamic>.from(resposta),
    );
  }

  // Carrega somente categorias disponíveis.
  Future<List<CategoriaServico>> listarCategorias() async {
    final resposta = await _apiClient.get('categorias');

    if (resposta is! List) {
      throw const FormatException(
        'Resposta inválida ao consultar categorias.',
      );
    }

    return resposta
        .whereType<Map>()
        .map(
          (item) => CategoriaServico.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList()
        .where((categoria) => categoria.ativa)
        .toList();
  }

  // Consulta os detalhes públicos de um profissional.
  Future<ProfissionalPublicoDetalhe> obterDetalhe(
    String profissionalId,
  ) async {
    final resposta = await _apiClient.get(
      'profissionais/$profissionalId',
    );

    if (resposta is! Map) {
      throw const FormatException(
        'Resposta inválida ao consultar profissional.',
      );
    }

    return ProfissionalPublicoDetalhe.fromJson(
      Map<String, dynamic>.from(resposta),
    );
  }

  void close() {
    _apiClient.close();
  }
}
