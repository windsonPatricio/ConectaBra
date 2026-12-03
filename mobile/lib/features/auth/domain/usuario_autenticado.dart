
class UsuarioAutenticado {
  const UsuarioAutenticado({
    required this.id,
    required this.nome,
    required this.email,
    required this.telefone,
    required this.tipo,
    required this.ativo,
  });

  final String id;
  final String nome;
  final String email;
  final String telefone;
  final String tipo;
  final bool ativo;

  factory UsuarioAutenticado.fromJson(Map<String, dynamic> json) {
    return UsuarioAutenticado(
      id: json['id'] as String,
      nome: json['nome'] as String? ?? '',
      email: json['email'] as String? ?? '',
      telefone: json['telefone'] as String? ?? '',
      tipo: json['tipo'] as String? ?? '',
      ativo: json['ativo'] as bool? ?? false,
    );
  }
}
