import 'notificacao.dart';

class PaginaNotificacoes {
  const PaginaNotificacoes({
    required this.notificacoes,
    required this.paginaAtual,
    required this.totalPaginas,
    required this.totalElementos,
    required this.temMais,
  });

  final List<Notificacao> notificacoes;
  final int paginaAtual;
  final int totalPaginas;
  final int totalElementos;
  final bool temMais;

  factory PaginaNotificacoes.fromJson(
    Map<String, dynamic> json,
  ) {
    final conteudo = json['content'] as List? ?? [];

    return PaginaNotificacoes(
      notificacoes: conteudo.map((item) {
        return Notificacao.fromJson(
          Map<String, dynamic>.from(item as Map),
        );
      }).toList(),
      paginaAtual: (json['number'] as num?)?.toInt() ?? 0,
      totalPaginas: (json['totalPages'] as num?)?.toInt() ?? 0,
      totalElementos: (json['totalElements'] as num?)?.toInt() ?? 0,
      temMais: json['last'] == false,
    );
  }
}
