import 'perfil_profissional.dart';

class ProfissionalPublicoDetalhe {
  const ProfissionalPublicoDetalhe({
    required this.id,
    required this.nome,
    this.descricao,
    this.whatsappE164,
    this.municipio,
    this.uf,
    this.fotoUrl,
    required this.categorias,
  });

  final String id;
  final String nome;
  final String? descricao;
  final String? whatsappE164;
  final String? municipio;
  final String? uf;
  final String? fotoUrl;
  final List<CategoriaProfissional> categorias;

  factory ProfissionalPublicoDetalhe.fromJson(
    Map<String, dynamic> json,
  ) {
    final lista = json['categorias'] as List? ?? [];

    return ProfissionalPublicoDetalhe(
      id: json['id'] as String,
      nome: json['nome'] as String? ?? '',
      descricao: json['descricao'] as String?,
      whatsappE164: json['whatsappE164'] as String?,
      municipio: json['municipio'] as String?,
      uf: json['uf'] as String?,
      fotoUrl: json['fotoUrl'] as String?,
      categorias: lista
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
