import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage_service.dart';

class AuthService {
  AuthService({
    ApiClient? apiClient,
    TokenStorageService? tokenStorage,
  })  : _apiClient = apiClient ?? ApiClient(),
        _tokenStorage = tokenStorage ?? TokenStorageService();

  final ApiClient _apiClient;
  final TokenStorageService _tokenStorage;

  // Realiza login e armazena o JWT.
  Future<void> login({
    required String email,
    required String senha,
  }) async {
    final resposta = await _apiClient.post(
      'auth/login',
      body: {
        'email': email.trim(),
        'senha': senha,
      },
    );

    if (resposta is! Map<String, dynamic>) {
      throw const FormatException(
        'Resposta inválida do servidor.',
      );
    }

    final accessToken = resposta['accessToken'];
    final expiresInSeconds = resposta['expiresInSeconds'];

    if (accessToken is! String ||
        accessToken.isEmpty ||
        expiresInSeconds is! num ||
        expiresInSeconds <= 0) {
      throw const FormatException(
        'Dados de autenticação inválidos.',
      );
    }

    await _tokenStorage.salvarToken(
      accessToken,
      expiresInSeconds: expiresInSeconds.toInt(),
    );
  }

  // Recupera o token caso exista uma sessão válida.
  Future<String?> obterToken() async {
    return _tokenStorage.obterTokenValido();
  }

  // Verifica se existe uma sessão válida.
  Future<bool> possuiSessao() async {
    final token = await obterToken();
    return token != null;
  }

  // Encerra a sessão.
  Future<void> logout() async {
    await _tokenStorage.limparToken();
  }

  void close() {
    _apiClient.close();
  }
}
