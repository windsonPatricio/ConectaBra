class Notificacao {
  const Notificacao({
    required this.id,
    required this.solicitacaoId,
    required this.tipo,
    required this.titulo,
    required this.mensagem,
    required this.lida,
    required this.criadaEm,
    this.lidaEm,
  });

  final String id;
  final String solicitacaoId;
  final String tipo;
  final String titulo;
  final String mensagem;
  final bool lida;
  final DateTime criadaEm;
  final DateTime? lidaEm;

  factory Notificacao.fromJson(Map<String, dynamic> json) {
    return Notificacao(
      id: json['id'] as String,
      solicitacaoId: json['solicitacaoId'] as String,
      tipo: json['tipo'] as String,
      titulo: json['titulo'] as String,
      mensagem: json['mensagem'] as String,
      lida: json['lida'] as bool? ?? false,
      criadaEm: DateTime.parse(json['criadaEm'] as String),
      lidaEm: json['lidaEm'] == null
          ? null
          : DateTime.parse(json['lidaEm'] as String),
    );
  }

  Notificacao copyWith({
    bool? lida,
    DateTime? lidaEm,
  }) {
    return Notificacao(
      id: id,
      solicitacaoId: solicitacaoId,
      tipo: tipo,
      titulo: titulo,
      mensagem: mensagem,
      lida: lida ?? this.lida,
      criadaEm: criadaEm,
      lidaEm: lidaEm ?? this.lidaEm,
    );
  }
}
