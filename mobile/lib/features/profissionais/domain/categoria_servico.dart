class CategoriaServico {
  const CategoriaServico({
    required this.id,
    required this.nome,
    required this.ativa,
  });

  final String id;
  final String nome;
  final bool ativa;

  factory CategoriaServico.fromJson(Map<String, dynamic> json) {
    return CategoriaServico(
      id: json['id'] as String,
      nome: json['nome'] as String? ?? '',
      ativa: json['ativa'] as bool? ?? false,
    );
  }
}
