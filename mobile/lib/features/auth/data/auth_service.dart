import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage_service.dart';
import '../domain/usuario_autenticado.dart';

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

  // Realiza cadastro, recebe o JWT e inicia a sessão.
  Future<void> cadastrar({
    required String nome,
    required String email,
    required String telefone,
    required String senha,
    required String tipo,
  }) async {
    final resposta = await _apiClient.post(
      'auth/cadastro',
      body: {
        'nome': nome.trim(),
        'email': email.trim(),
        'telefone': telefone.trim(),
        'senha': senha,
        'tipo': tipo,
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


  // Solicita o envio do código de recuperação por e-mail.
  Future<void> solicitarRecuperacaoSenha({
    required String email,
  }) async {
    final resposta = await _apiClient.post(
      'auth/recuperacao-senha/solicitar',
      body: {
        'email': email.trim(),
      },
    );

    if (resposta is! Map<String, dynamic> ||
        resposta['mensagem'] is! String) {
      throw const FormatException(
        'Resposta inválida do servidor.',
      );
    }
  }

  // Valida o código e solicita a redefinição da senha.
  Future<void> redefinirSenha({
    required String email,
    required String codigo,
    required String novaSenha,
  }) async {
    final resposta = await _apiClient.post(
      'auth/recuperacao-senha/redefinir',
      body: {
        'email': email.trim(),
        'codigo': codigo.trim(),
        'novaSenha': novaSenha,
      },
    );

    if (resposta is! Map<String, dynamic> ||
        resposta['mensagem'] is! String) {
      throw const FormatException(
        'Resposta inválida do servidor.',
      );
    }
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

  // Consulta os dados do usuário autenticado no backend.
  Future<UsuarioAutenticado> obterUsuarioAtual() async {
    final token = await _tokenStorage.obterTokenValido();

    if (token == null) {
      throw Exception(
        'Sua sessão expirou. Faça login novamente.',
      );
    }

    final resposta = await _apiClient.get(
      'auth/me',
      token: token,
    );

    if (resposta is! Map) {
      throw const FormatException(
        'Resposta inválida ao consultar usuário autenticado.',
      );
    }

    return UsuarioAutenticado.fromJson(
      Map<String, dynamic>.from(resposta),
    );
  }

  // Encerra a sessão.
  Future<void> logout() async {
    await _tokenStorage.limparToken();
  }

  void close() {
    _apiClient.close();
  }
}
