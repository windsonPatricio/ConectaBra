import 'solicitacao_servico.dart';

class PaginaSolicitacoes {
  const PaginaSolicitacoes({
    required this.content,
    required this.pagina,
    required this.tamanho,
    required this.totalPaginas,
    required this.totalElementos,
  });

  final List<SolicitacaoServico> content;
  final int pagina;
  final int tamanho;
  final int totalPaginas;
  final int totalElementos;

  factory PaginaSolicitacoes.fromJson(
    Map<String, dynamic> json,
  ) {
    final conteudo = json['content'] as List<dynamic>? ?? [];

    return PaginaSolicitacoes(
      content: conteudo
          .map(
            (item) => SolicitacaoServico.fromJson(
              item as Map<String, dynamic>,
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
