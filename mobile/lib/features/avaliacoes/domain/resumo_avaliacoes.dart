import 'avaliacao.dart';

class ResumoAvaliacoes {
  const ResumoAvaliacoes({
    required this.media,
    required this.totalAvaliacoes,
    required this.avaliacoes,
    required this.totalPaginas,
    required this.paginaAtual,
    required this.temMais,
  });

  final double media;
  final int totalAvaliacoes;
  final List<Avaliacao> avaliacoes;
  final int totalPaginas;
  final int paginaAtual;
  final bool temMais;

  factory ResumoAvaliacoes.fromJson(
    Map<String, dynamic> json,
  ) {
    final pagina = json['avaliacoes'] is Map
        ? Map<String, dynamic>.from(json['avaliacoes'] as Map)
        : <String, dynamic>{};

    final conteudo = pagina['content'] is List ? pagina['content'] as List : [];

    return ResumoAvaliacoes(
      media: (json['media'] as num?)?.toDouble() ?? 0.0,
      totalAvaliacoes: (json['totalAvaliacoes'] as num?)?.toInt() ?? 0,
      avaliacoes: conteudo
          .whereType<Map>()
          .map(
            (item) => Avaliacao.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
      totalPaginas: (pagina['totalPages'] as num?)?.toInt() ?? 0,
      paginaAtual: (pagina['number'] as num?)?.toInt() ?? 0,
      temMais: pagina['last'] == false,
    );
  }
}
