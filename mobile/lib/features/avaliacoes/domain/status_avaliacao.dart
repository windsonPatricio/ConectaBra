import 'avaliacao.dart';

class StatusAvaliacao {
  const StatusAvaliacao({
    required this.avaliada,
    this.avaliacao,
  });

  final bool avaliada;
  final Avaliacao? avaliacao;

  factory StatusAvaliacao.fromJson(Map<String, dynamic> json) {
    final dados = json['avaliacao'];

    return StatusAvaliacao(
      avaliada: json['avaliada'] == true,
      avaliacao: dados is Map
          ? Avaliacao.fromJson(
              Map<String, dynamic>.from(dados),
            )
          : null,
    );
  }
}
