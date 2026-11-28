class SolicitacaoServico {
  const SolicitacaoServico({
    required this.id,
    required this.clienteId,
    required this.clienteNome,
    required this.profissionalId,
    required this.profissionalNome,
    required this.categoriaId,
    required this.categoriaNome,
    required this.descricao,
    required this.localServico,
    required this.status,
    required this.criadaEm,
    required this.atualizadaEm,
  });

  final String id;
  final String clienteId;
  final String clienteNome;
  final String profissionalId;
  final String profissionalNome;
  final String categoriaId;
  final String categoriaNome;
  final String descricao;
  final String localServico;
  final String status;
  final DateTime criadaEm;
  final DateTime atualizadaEm;

  factory SolicitacaoServico.fromJson(Map<String, dynamic> json) {
    return SolicitacaoServico(
      id: json['id'] as String,
      clienteId: json['clienteId'] as String,
      clienteNome: json['clienteNome'] as String,
      profissionalId: json['profissionalId'] as String,
      profissionalNome: json['profissionalNome'] as String,
      categoriaId: json['categoriaId'] as String,
      categoriaNome: json['categoriaNome'] as String,
      descricao: json['descricao'] as String,
      localServico: json['localServico'] as String,
      status: json['status'] as String,
      criadaEm: DateTime.parse(json['criadaEm'] as String),
      atualizadaEm: DateTime.parse(json['atualizadaEm'] as String),
    );
  }
}
