class AnexoSolicitacao {
  const AnexoSolicitacao({
    required this.id,
    required this.tipoMime,
    required this.enviadoPorId,
    required this.enviadoPorNome,
    required this.criadoEm,
    required this.urlDownload,
  });

  final String id;
  final String tipoMime;
  final String enviadoPorId;
  final String enviadoPorNome;
  final DateTime criadoEm;
  final String urlDownload;

  factory AnexoSolicitacao.fromJson(
    Map<String, dynamic> json,
  ) {
    return AnexoSolicitacao(
      id: json['id'] as String,
      tipoMime: json['tipoMime'] as String,
      enviadoPorId: json['enviadoPorId'] as String,
      enviadoPorNome: json['enviadoPorNome'] as String,
      criadoEm: DateTime.parse(json['criadoEm'] as String),
      urlDownload: json['urlDownload'] as String,
    );
  }
}
