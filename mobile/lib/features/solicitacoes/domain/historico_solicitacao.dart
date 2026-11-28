class HistoricoSolicitacao {
  const HistoricoSolicitacao({
    required this.id,
    required this.statusAnterior,
    required this.statusNovo,
    required this.atorId,
    required this.atorNome,
    required this.motivo,
    required this.criadoEm,
  });

  final String id;
  final String? statusAnterior;
  final String statusNovo;
  final String atorId;
  final String atorNome;
  final String? motivo;
  final DateTime criadoEm;

  factory HistoricoSolicitacao.fromJson(
    Map<String, dynamic> json,
  ) {
    return HistoricoSolicitacao(
      id: json['id'] as String,
      statusAnterior: json['statusAnterior'] as String?,
      statusNovo: json['statusNovo'] as String,
      atorId: json['atorId'] as String,
      atorNome: json['atorNome'] as String,
      motivo: json['motivo'] as String?,
      criadoEm: DateTime.parse(json['criadoEm'] as String),
    );
  }
}
