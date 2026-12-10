import 'dart:convert';

import 'package:http/http.dart' as http;

class EstadoBrasil {
  const EstadoBrasil({
    required this.id,
    required this.sigla,
    required this.nome,
  });

  final int id;
  final String sigla;
  final String nome;

  factory EstadoBrasil.fromJson(Map<String, dynamic> json) {
    return EstadoBrasil(
      id: (json['id'] as num).toInt(),
      sigla: json['sigla'] as String,
      nome: json['nome'] as String,
    );
  }
}

class MunicipioBrasil {
  const MunicipioBrasil({
    required this.id,
    required this.nome,
  });

  final int id;
  final String nome;

  factory MunicipioBrasil.fromJson(Map<String, dynamic> json) {
    return MunicipioBrasil(
      id: (json['id'] as num).toInt(),
      nome: json['nome'] as String,
    );
  }
}

class LocalidadesService {
  LocalidadesService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const String _baseUrl =
      'servicodados.ibge.gov.br';

  Future<dynamic> _consultar(Uri uri) async {
    final resposta = await _client
        .get(
          uri,
          headers: {
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (resposta.statusCode != 200) {
      throw Exception(
        'Erro ao consultar localidades: ${resposta.statusCode}',
      );
    }

    return jsonDecode(
      utf8.decode(resposta.bodyBytes),
    );
  }

  Future<List<EstadoBrasil>> listarEstados() async {
    final uri = Uri.https(
      _baseUrl,
      '/api/v1/localidades/estados',
      {'orderBy': 'nome'},
    );

    final dados = await _consultar(uri);

    if (dados is! List) {
      throw const FormatException(
        'Resposta inválida ao consultar estados.',
      );
    }

    return dados.map((item) {
      return EstadoBrasil.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  Future<List<MunicipioBrasil>> listarMunicipios(
    int idEstado,
  ) async {
    final uri = Uri.https(
      _baseUrl,
      '/api/v1/localidades/estados/$idEstado/municipios',
      {'orderBy': 'nome'},
    );

    final dados = await _consultar(uri);

    if (dados is! List) {
      throw const FormatException(
        'Resposta inválida ao consultar municípios.',
      );
    }

    return dados.map((item) {
      return MunicipioBrasil.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  void close() {
    _client.close();
  }
}