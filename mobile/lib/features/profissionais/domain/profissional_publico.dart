class ProfissionalPublico {
  const ProfissionalPublico({
    required this.id,
    required this.nome,
    this.descricao,
    this.municipio,
    this.uf,
    this.fotoUrl,
  });

  final String id;
  final String nome;
  final String? descricao;
  final String? municipio;
  final String? uf;
  final String? fotoUrl;

  factory ProfissionalPublico.fromJson(
    Map<String, dynamic> json,
  ) {
    return ProfissionalPublico(
      id: json['id'] as String,
      nome: json['nome'] as String? ?? '',
      descricao: json['descricao'] as String?,
      municipio: json['municipio'] as String?,
      uf: json['uf'] as String?,
      fotoUrl: json['fotoUrl'] as String?,
    );
  }
}

class PaginaProfissionais {
  const PaginaProfissionais({
    required this.content,
    required this.pagina,
    required this.tamanho,
    required this.totalPaginas,
    required this.totalElementos,
  });

  final List<ProfissionalPublico> content;
  final int pagina;
  final int tamanho;
  final int totalPaginas;
  final int totalElementos;

  bool get temProxima => pagina + 1 < totalPaginas;

  bool get temAnterior => pagina > 0;

  factory PaginaProfissionais.fromJson(
    Map<String, dynamic> json,
  ) {
    final lista = json['content'];

    if (lista is! List) {
      throw const FormatException(
        'Lista de profissionais inválida.',
      );
    }

    return PaginaProfissionais(
      content: lista
          .whereType<Map>()
          .map(
            (item) => ProfissionalPublico.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
      pagina: (json['number'] as num?)?.toInt() ?? 0,
      tamanho: (json['size'] as num?)?.toInt() ?? 10,
      totalPaginas: (json['totalPages'] as num?)?.toInt() ?? 0,
      totalElementos: (json['totalElements'] as num?)?.toInt() ?? 0,
    );
  }
}
