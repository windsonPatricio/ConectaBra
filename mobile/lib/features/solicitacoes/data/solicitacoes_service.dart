import '../../../core/network/api_client.dart';
import '../../auth/data/auth_service.dart';

import '../domain/solicitacao_servico.dart';
import '../domain/historico_solicitacao.dart';
import '../domain/pagina_solicitacoes.dart';

import 'dart:typed_data';
import '../domain/anexo_solicitacao.dart';

class SolicitacoesService {
  SolicitacoesService({
    ApiClient? apiClient,
    AuthService? authService,
  })  : _apiClient = apiClient ?? ApiClient(),
        _authService = authService ?? AuthService();

  final ApiClient _apiClient;
  final AuthService _authService;

  // Recupera o token da sessão atual.
  Future<String> _obterToken() async {
    final token = await _authService.obterToken();

    if (token == null || token.isEmpty) {
      throw const FormatException(
        'Sua sessão expirou. Faça login novamente.',
      );
    }

    return token;
  }

  // Garante que a resposta recebida seja um objeto JSON.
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

  // 1. Criar uma solicitação.
  Future<SolicitacaoServico> criar({
    required String profissionalId,
    required String categoriaId,
    required String descricao,
    required String localServico,
  }) async {
    final token = await _obterToken();

    final resposta = await _apiClient.post(
      'solicitacoes',
      token: token,
      body: {
        'profissionalId': profissionalId,
        'categoriaId': categoriaId,
        'descricao': descricao.trim(),
        'localServico': localServico.trim(),
      },
    );

    return SolicitacaoServico.fromJson(
      _validarMapa(resposta),
    );
  }

  // 2. Listar solicitações enviadas pelo cliente.
  Future<PaginaSolicitacoes> listarMinhas({
    int pagina = 0,
    int tamanho = 10,
  }) async {
    if (pagina < 0 || tamanho < 1 || tamanho > 50) {
      throw ArgumentError(
        'Informe uma paginação válida.',
      );
    }

    final token = await _obterToken();

    final resposta = await _apiClient.get(
      'solicitacoes/minhas?page=$pagina&size=$tamanho',
      token: token,
    );

    return PaginaSolicitacoes.fromJson(
      _validarMapa(resposta),
    );
  }

  // 3. Listar solicitações recebidas pelo profissional.
  Future<PaginaSolicitacoes> listarRecebidas({
    int pagina = 0,
    int tamanho = 10,
  }) async {
    if (pagina < 0 || tamanho < 1 || tamanho > 50) {
      throw ArgumentError(
        'Informe uma paginação válida.',
      );
    }

    final token = await _obterToken();

    final resposta = await _apiClient.get(
      'solicitacoes/recebidas?page=$pagina&size=$tamanho',
      token: token,
    );

    return PaginaSolicitacoes.fromJson(
      _validarMapa(resposta),
    );
  }

  // 4. Consultar detalhes de uma solicitação.
  Future<SolicitacaoServico> obterDetalhe(
    String solicitacaoId,
  ) async {
    final token = await _obterToken();

    final resposta = await _apiClient.get(
      'solicitacoes/$solicitacaoId',
      token: token,
    );

    return SolicitacaoServico.fromJson(
      _validarMapa(resposta),
    );
  }

  // 5. Consultar histórico de movimentações.
  Future<List<HistoricoSolicitacao>> listarHistorico(
    String solicitacaoId,
  ) async {
    final token = await _obterToken();

    final resposta = await _apiClient.get(
      'solicitacoes/$solicitacaoId/historico',
      token: token,
    );

    if (resposta is! List) {
      throw const FormatException(
        'Histórico recebido em formato inválido.',
      );
    }

    return resposta.map((item) {
      if (item is! Map) {
        throw const FormatException(
          'Registro de histórico inválido.',
        );
      }

      return HistoricoSolicitacao.fromJson(
        Map<String, dynamic>.from(item),
      );
    }).toList();
  }

  // 6. Aceitar ou atualizar o andamento da solicitação.
  Future<SolicitacaoServico> atualizarStatus({
    required String solicitacaoId,
    required String status,
    String? motivo,
  }) async {
    final token = await _obterToken();

    final resposta = await _apiClient.patch(
      'solicitacoes/$solicitacaoId/status',
      token: token,
      body: {
        'status': status,
        'motivo': motivo,
      },
    );

    return SolicitacaoServico.fromJson(
      _validarMapa(resposta),
    );
  }

  // 7. Confirmar conclusão pelo cliente.
  Future<SolicitacaoServico> confirmarConclusao(
    String solicitacaoId,
  ) async {
    final token = await _obterToken();

    final resposta = await _apiClient.post(
      'solicitacoes/$solicitacaoId/confirmar-conclusao',
      token: token,
      body: {},
    );

    return SolicitacaoServico.fromJson(
      _validarMapa(resposta),
    );
  }

  // 8. Cancelar solicitação.
  Future<SolicitacaoServico> cancelar({
    required String solicitacaoId,
    required String motivo,
  }) async {
    if (motivo.trim().isEmpty) {
      throw ArgumentError(
        'Informe o motivo do cancelamento.',
      );
    }

    final token = await _obterToken();

    final resposta = await _apiClient.patch(
      'solicitacoes/$solicitacaoId/cancelar',
      token: token,
      body: {
        'motivo': motivo.trim(),
      },
    );

    return SolicitacaoServico.fromJson(
      _validarMapa(resposta),
    );
  }

  // Identifica o tipo da conta autenticada.
  Future<String> obterTipoUsuario() async {
    final token = await _obterToken();

    final resposta = await _apiClient.get(
      'auth/me',
      token: token,
    );

    final usuario = _validarMapa(resposta);

    final tipo = usuario['tipo'];

    if (tipo is! String || tipo.isEmpty) {
      throw const FormatException(
        'Não foi possível identificar o tipo da conta.',
      );
    }

    return tipo;
  }

  Future<List<AnexoSolicitacao>> listarAnexos(
    String solicitacaoId,
  ) async {
    final token = await _obterToken();

    final resposta = await _apiClient.get(
      'solicitacoes/$solicitacaoId/anexos',
      token: token,
    );

    if (resposta is! List) {
      throw const FormatException(
        'Lista de anexos inválida.',
      );
    }

    return resposta.map((item) {
      return AnexoSolicitacao.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  Future<Uint8List> baixarAnexo({
    required String solicitacaoId,
    required String anexoId,
  }) async {
    final token = await _obterToken();

    return _apiClient.getBytes(
      'solicitacoes/$solicitacaoId/anexos/$anexoId/arquivo',
      token: token,
    );
  }

  Future<AnexoSolicitacao> enviarAnexo({
    required String solicitacaoId,
    required Uint8List bytes,
    required String nomeArquivo,
  }) async {
    if (bytes.isEmpty) {
      throw ArgumentError('O arquivo está vazio.');
    }

    if (bytes.length > 5 * 1024 * 1024) {
      throw ArgumentError('A imagem deve ter no máximo 5 MB.');
    }

    final token = await _obterToken();

    final resposta = await _apiClient.enviarArquivoBytes(
      'solicitacoes/$solicitacaoId/anexos',
      bytes: bytes,
      nomeArquivo: nomeArquivo,
      token: token,
    );

    return AnexoSolicitacao.fromJson(
      _validarMapa(resposta),
    );
  }

  void close() {
    _apiClient.close();
    _authService.close();
  }
}
