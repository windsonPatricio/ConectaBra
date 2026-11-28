import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage_service.dart';

import '../domain/perfil_profissional.dart';
import '../domain/categoria_servico.dart';

import 'dart:typed_data';

class ProfissionalPerfilService {
  ProfissionalPerfilService({
    ApiClient? apiClient,
    TokenStorageService? tokenStorage,
  })  : _apiClient = apiClient ?? ApiClient(),
        _tokenStorage = tokenStorage ?? TokenStorageService();

  final ApiClient _apiClient;
  final TokenStorageService _tokenStorage;

  Future<String> _obterToken() async {
    final token = await _tokenStorage.obterTokenValido();

    if (token == null) {
      throw Exception(
        'Sua sessão expirou. Faça login novamente.',
      );
    }

    return token;
  }

  // Consulta o perfil do profissional autenticado.
  Future<PerfilProfissional> obterMeuPerfil() async {
    final token = await _obterToken();

    final resposta = await _apiClient.get(
      'perfil-profissional/me',
      token: token,
    );

    if (resposta is! Map) {
      throw const FormatException(
        'Resposta inválida ao consultar o perfil.',
      );
    }

    return PerfilProfissional.fromJson(
      Map<String, dynamic>.from(resposta),
    );
  }

  // Consulta as categorias disponíveis.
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
        .toList();
  }

  // Atualiza os dados do perfil e as especialidades.
  Future<PerfilProfissional> atualizarPerfil({
    required String descricao,
    required String whatsappE164,
    required String municipio,
    required String uf,
    required List<String> categoriasIds,
  }) async {
    final token = await _obterToken();

    final resposta = await _apiClient.patch(
      'perfil-profissional/me',
      token: token,
      body: {
        'descricao': descricao,
        'whatsappE164': whatsappE164,
        'municipio': municipio,
        'uf': uf,
        'categoriasIds': categoriasIds,
      },
    );

    if (resposta is! Map) {
      throw const FormatException(
        'Resposta inválida ao atualizar o perfil.',
      );
    }

    return PerfilProfissional.fromJson(
      Map<String, dynamic>.from(resposta),
    );
  }

  Future<PerfilProfissional> atualizarFoto({
    required Uint8List bytes,
    required String nomeArquivo,
  }) async {
    final token = await _obterToken();

    final resposta = await _apiClient.enviarArquivoBytes(
      'perfil-profissional/me/foto',
      bytes: bytes,
      nomeArquivo: nomeArquivo,
      token: token,
    );

    if (resposta is! Map) {
      throw const FormatException(
        'Resposta inválida ao atualizar a fotografia.',
      );
    }

    return PerfilProfissional.fromJson(
      Map<String, dynamic>.from(resposta),
    );
  }

  void close() {
    _apiClient.close();
  }
}
