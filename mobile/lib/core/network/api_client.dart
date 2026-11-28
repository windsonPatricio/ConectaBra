import 'dart:convert';

import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Uri _uri(String path) {
    final caminho = path.startsWith('/') ? path.substring(1) : path;

    return Uri.parse('${ApiConfig.baseUrl}/$caminho');
  }

  Map<String, String> _headers({String? token}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };

    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  // GET: consultar dados.
  Future<dynamic> get(
    String path, {
    String? token,
  }) async {
    final response = await _client.get(
      _uri(path),
      headers: _headers(token: token),
    );

    return _processarResposta(response);
  }

  // GET: baixar arquivos protegidos por autenticação.
  Future<Uint8List> getBytes(
    String path, {
    required String token,
  }) async {
    final response = await _client.get(
      _uri(path),
      headers: {
        ..._headers(token: token),
        'Accept': 'image/*',
      },
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      _processarResposta(response);
    }

    return response.bodyBytes;
  }

  // POST: enviar dados JSON, incluindo login.
  Future<dynamic> post(
    String path, {
    required Map<String, dynamic> body,
    String? token,
  }) async {
    final response = await _client.post(
      _uri(path),
      headers: {
        ..._headers(token: token),
        'Content-Type': 'application/json; charset=utf-8',
      },
      body: jsonEncode(body),
    );

    return _processarResposta(response);
  }

  // PATCH: atualizar dados.
  Future<dynamic> patch(
    String path, {
    required Map<String, dynamic> body,
    required String token,
  }) async {
    final response = await _client.patch(
      _uri(path),
      headers: {
        ..._headers(token: token),
        'Content-Type': 'application/json; charset=utf-8',
      },
      body: jsonEncode(body),
    );

    return _processarResposta(response);
  }

  // Multipart: enviar fotografia de perfil.
  Future<dynamic> enviarArquivo(
    String path, {
    required String caminhoArquivo,
    required String token,
    String nomeCampo = 'arquivo',
  }) async {
    final request = http.MultipartRequest(
      'POST',
      _uri(path),
    );

    request.headers.addAll(
      _headers(token: token),
    );

    request.files.add(
      await http.MultipartFile.fromPath(
        nomeCampo,
        caminhoArquivo,
      ),
    );

    final streamedResponse = await _client.send(request);

    final response = await http.Response.fromStream(
      streamedResponse,
    );

    return _processarResposta(response);
  }

  // Tratamento centralizado das respostas.
  dynamic _processarResposta(http.Response response) {
    dynamic body;

    if (response.body.isNotEmpty) {
      try {
        body = jsonDecode(response.body);
      } catch (_) {
        body = response.body;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        response.statusCode,
        body,
      );
    }

    return body;
  }

  // Envia uma imagem utilizando bytes, compatível com Web, Android e iOS.
  Future<dynamic> enviarArquivoBytes(
    String path, {
    required Uint8List bytes,
    required String nomeArquivo,
    required String token,
    String nomeCampo = 'arquivo',
  }) async {
    final request = http.MultipartRequest(
      'POST',
      _uri(path),
    );

    request.headers.addAll(
      _headers(token: token),
    );

    request.files.add(
      http.MultipartFile.fromBytes(
        nomeCampo,
        bytes,
        filename: nomeArquivo,
      ),
    );

    final streamedResponse = await _client.send(request);

    final response = await http.Response.fromStream(
      streamedResponse,
    );

    return _processarResposta(response);
  }

  void close() {
    _client.close();
  }
}

class ApiException implements Exception {
  const ApiException(this.statusCode, this.body);

  final int statusCode;
  final dynamic body;

  @override
  String toString() {
    return 'Falha na API (HTTP $statusCode): $body';
  }
}
