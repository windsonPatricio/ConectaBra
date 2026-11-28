class PerfilProfissional {
  const PerfilProfissional({
    required this.id,
    required this.nome,
    this.descricao,
    this.whatsappE164,
    this.municipio,
    this.uf,
    this.fotoUrl,
    required this.situacao,
    required this.categorias,
  });

  final String id;
  final String nome;
  final String? descricao;
  final String? whatsappE164;
  final String? municipio;
  final String? uf;
  final String? fotoUrl;
  final String situacao;
  final List<CategoriaProfissional> categorias;

  factory PerfilProfissional.fromJson(Map<String, dynamic> json) {
    final categoriasJson = json['categorias'] as List? ?? [];

    return PerfilProfissional(
      id: json['id'] as String,
      nome: json['nome'] as String? ?? '',
      descricao: json['descricao'] as String?,
      whatsappE164: json['whatsappE164'] as String?,
      municipio: json['municipio'] as String?,
      uf: json['uf'] as String?,
      fotoUrl: json['fotoUrl'] as String?,
      situacao: json['situacao'] as String? ?? 'PENDENTE',
      categorias: categoriasJson
          .whereType<Map>()
          .map(
            (item) => CategoriaProfissional.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
    );
  }
}

class CategoriaProfissional {
  const CategoriaProfissional({
    required this.id,
    required this.nome,
  });

  final String id;
  final String nome;

  factory CategoriaProfissional.fromJson(Map<String, dynamic> json) {
    return CategoriaProfissional(
      id: json['id'] as String,
      nome: json['nome'] as String? ?? '',
    );
  }
}
