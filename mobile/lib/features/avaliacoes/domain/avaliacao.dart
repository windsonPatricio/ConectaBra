class Avaliacao {
  const Avaliacao({
    required this.id,
    required this.solicitacaoId,
    required this.nota,
    required this.criadaEm,
    this.comentario,
  });

  final String id;
  final String solicitacaoId;
  final int nota;
  final String? comentario;
  final DateTime criadaEm;

  factory Avaliacao.fromJson(Map<String, dynamic> json) {
    return Avaliacao(
      id: json['id'].toString(),
      solicitacaoId: json['solicitacaoId'].toString(),
      nota: (json['nota'] as num).toInt(),
      comentario: json['comentario']?.toString(),
      criadaEm: DateTime.parse(json['criadaEm'].toString()),
    );
  }
}
