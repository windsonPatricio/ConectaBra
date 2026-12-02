import '../../../core/network/api_client.dart';
import '../../auth/data/auth_service.dart';

import '../domain/notificacao.dart';
import '../domain/pagina_notificacoes.dart';

class NotificacoesService {
  NotificacoesService({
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

  // 1. Listar notificações do usuário.
  Future<PaginaNotificacoes> listar({
    int pagina = 0,
    int tamanho = 20,
  }) async {
    if (pagina < 0 || tamanho < 1 || tamanho > 50) {
      throw ArgumentError(
        'Informe uma paginação válida.',
      );
    }

    final token = await _obterToken();

    final resposta = await _apiClient.get(
      'notificacoes?page=$pagina&size=$tamanho',
      token: token,
    );

    return PaginaNotificacoes.fromJson(
      _validarMapa(resposta),
    );
  }

  // 2. Consultar quantidade de notificações não lidas.
  Future<int> contarNaoLidas() async {
    final token = await _obterToken();

    final resposta = await _apiClient.get(
      'notificacoes/nao-lidas/contagem',
      token: token,
    );

    if (resposta is num) {
      return resposta.toInt();
    }

    if (resposta is String) {
      final quantidade = int.tryParse(resposta);

      if (quantidade != null) {
        return quantidade;
      }
    }

    throw const FormatException(
      'Contagem de notificações inválida.',
    );
  }

  // 3. Marcar uma notificação como lida.
  Future<Notificacao> marcarComoLida(
    String notificacaoId,
  ) async {
    final token = await _obterToken();

    final resposta = await _apiClient.patch(
      'notificacoes/$notificacaoId/ler',
      token: token,
      body: {},
    );

    return Notificacao.fromJson(
      _validarMapa(resposta),
    );
  }

  // 4. Marcar todas as notificações como lidas.
  Future<void> marcarTodasComoLidas() async {
    final token = await _obterToken();

    await _apiClient.patch(
      'notificacoes/ler-todas',
      token: token,
      body: {},
    );
  }

  void close() {
    _apiClient.close();
    _authService.close();
  }
}
