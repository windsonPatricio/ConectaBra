import '../../../core/network/api_client.dart';
import '../../auth/data/auth_service.dart';
import '../domain/status_avaliacao.dart';

import '../domain/avaliacao.dart';
import '../domain/resumo_avaliacoes.dart';

class AvaliacoesService {
  AvaliacoesService({
    ApiClient? apiClient,
    AuthService? authService,
  })  : _apiClient = apiClient ?? ApiClient(),
        _authService = authService ?? AuthService();

  final ApiClient _apiClient;
  final AuthService _authService;

  Future<String> _obterToken() async {
    final token = await _authService.obterToken();

    if (token == null || token.isEmpty) {
      throw const FormatException(
        'Sua sessão expirou. Faça login novamente.',
      );
    }

    return token;
  }

  Map<String, dynamic> _validarMapa(dynamic resposta) {
    if (resposta is Map<String, dynamic>) {
      return resposta;
    }

    if (resposta is Map) {
      return Map<String, dynamic>.from(resposta);
    }

    throw const FormatException(
      'Resposta inválida do servidor.',
    );
  }

  // 1. Registrar avaliação de uma solicitação concluída.
  Future<Avaliacao> criar({
    required String solicitacaoId,
    required int nota,
    String? comentario,
  }) async {
    if (nota < 1 || nota > 5) {
      throw ArgumentError(
        'A nota deve estar entre 1 e 5.',
      );
    }

    if (comentario != null && comentario.trim().length > 2000) {
      throw ArgumentError(
        'O comentário deve ter no máximo 2000 caracteres.',
      );
    }

    final token = await _obterToken();

    final resposta = await _apiClient.post(
      'avaliacoes/solicitacoes/$solicitacaoId',
      token: token,
      body: {
        'nota': nota,
        'comentario':
            comentario?.trim().isEmpty == true ? null : comentario?.trim(),
      },
    );

    return Avaliacao.fromJson(
      _validarMapa(resposta),
    );
  }

  // 2. Consultar avaliações públicas de um profissional.
  Future<ResumoAvaliacoes> listarPorProfissional({
    required String profissionalId,
    int pagina = 0,
    int tamanho = 5,
  }) async {
    if (pagina < 0 || tamanho < 1 || tamanho > 50) {
      throw ArgumentError(
        'Informe uma paginação válida.',
      );
    }

    final resposta = await _apiClient.get(
      'avaliacoes/profissional/$profissionalId'
      '?page=$pagina&size=$tamanho',
    );

    return ResumoAvaliacoes.fromJson(
      _validarMapa(resposta),
    );
  }

  // 3. Consultar se uma solicitação já foi avaliada.
  Future<StatusAvaliacao> obterStatusSolicitacao({
    required String solicitacaoId,
  }) async {
    final token = await _obterToken();

    final resposta = await _apiClient.get(
      'avaliacoes/solicitacoes/$solicitacaoId',
      token: token,
    );

    return StatusAvaliacao.fromJson(
      _validarMapa(resposta),
    );
  }

  void close() {
    _apiClient.close();
    _authService.close();
  }
}
