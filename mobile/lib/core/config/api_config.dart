class ApiConfig {
  // Android Emulator: 10.0.2.2 aponta para o computador host.
  // Para aparelho físico, utilize o IP do computador na rede local.

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080/api',
  );

  // Endereço principal do servidor, sem o /api.
  static String get serverBaseUrl {
    return Uri.parse(baseUrl).origin;
  }

  // Ajusta URLs de imagens geradas pelo backend para o dispositivo.
  static String resolverUrlImagem(String? url) {
    if (url == null || url.isEmpty) {
      return '';
    }

    final imagemUri = Uri.tryParse(url);
    final servidorUri = Uri.parse(baseUrl);

    if (imagemUri == null) {
      return '';
    }

    if (imagemUri.host == 'localhost' || imagemUri.host == '127.0.0.1') {
      return imagemUri
          .replace(
            scheme: servidorUri.scheme,
            host: servidorUri.host,
            port: servidorUri.hasPort ? servidorUri.port : null,
          )
          .toString();
    }

    return url;
  }
}
