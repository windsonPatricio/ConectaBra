import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorageService {
  TokenStorageService({
    FlutterSecureStorage? storage,
  }) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String _tokenKey = 'access_token';
  static const String _expirationKey = 'access_token_expiration';

  // Salva o token e seu horário de expiração.
  Future<void> salvarToken(
    String accessToken, {
    required int expiresInSeconds,
  }) async {
    final expiracao = DateTime.now()
        .add(Duration(seconds: expiresInSeconds))
        .millisecondsSinceEpoch
        .toString();

    await _storage.write(
      key: _tokenKey,
      value: accessToken,
    );

    await _storage.write(
      key: _expirationKey,
      value: expiracao,
    );
  }

  // Recupera somente um token ainda válido.
  Future<String?> obterTokenValido() async {
    final token = await _storage.read(key: _tokenKey);
    final expiracaoTexto = await _storage.read(key: _expirationKey);

    final expiracao = int.tryParse(expiracaoTexto ?? '');

    if (token == null || expiracao == null) {
      await limparToken();
      return null;
    }

    final agora = DateTime.now().millisecondsSinceEpoch;

    if (agora >= expiracao) {
      await limparToken();
      return null;
    }

    return token;
  }

  // Remove os dados da sessão.
  Future<void> limparToken() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _expirationKey);
  }
}
