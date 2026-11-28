import 'package:flutter/material.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../data/profissional_perfil_service.dart';
import '../domain/perfil_profissional.dart';
import 'editar_perfil_profissional_screen.dart';



class PerfilProfissionalScreen extends StatefulWidget {
  const PerfilProfissionalScreen({super.key});

  @override
  State<PerfilProfissionalScreen> createState() =>
      _PerfilProfissionalScreenState();
}

class _PerfilProfissionalScreenState extends State<PerfilProfissionalScreen> {
  final _service = ProfissionalPerfilService();
  PerfilProfissional? _perfil;

  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarPerfil();
  }

  @override
  void dispose() {
    _service.close();
    super.dispose();
    
  }

  Future<void> _abrirEdicao() async {
    if (_perfil == null) return;

    final resultado = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EditarPerfilProfissionalScreen(
          perfil: _perfil!,
        ),
      ),
    );

    if (!mounted) return;

    if (resultado is PerfilProfissional) {
      setState(() {
        _perfil = resultado;
      });
    }
  }

  Future<void> _carregarPerfil() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final perfil = await _service.obterMeuPerfil();

      if (!mounted) return;

      setState(() {
        _perfil = perfil;
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _erro = e.statusCode == 401
            ? 'Sua sessão expirou. Faça login novamente.'
            : 'Não foi possível consultar seu perfil.';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _erro = 'Não foi possível conectar ao servidor.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  Widget _fotoPadrao() {
    return CircleAvatar(
      radius: 55,
      backgroundColor: Colors.blueGrey.shade100,
      child: Icon(
        Icons.person,
        size: 65,
        color: Colors.blueGrey.shade700,
      ),
    );
  }

  Widget _construirFoto() {
    final url = ApiConfig.resolverUrlImagem(_perfil?.fotoUrl);

    if (url.isEmpty) {
      return _fotoPadrao();
    }

    return ClipOval(
      child: Image.network(
        url,
        width: 110,
        height: 110,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fotoPadrao(),
      ),
    );
  }

  Color _corSituacao(String situacao) {
    switch (situacao) {
      case 'ATIVO':
        return Colors.green;
      case 'PENDENTE':
        return Colors.orange;
      case 'SUSPENSO':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _textoSituacao(String situacao) {
    switch (situacao) {
      case 'ATIVO':
        return 'Perfil ativo';
      case 'PENDENTE':
        return 'Aguardando aprovação';
      case 'SUSPENSO':
        return 'Perfil suspenso';
      default:
        return situacao;
    }
  }

  Widget _informacao({
    required IconData icone,
    required String titulo,
    required String valor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, color: Colors.blueGrey),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meu perfil profissional'),
        actions: [
          IconButton(
            tooltip: 'Editar perfil',
            onPressed: _carregando ? null : _abrirEdicao,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Atualizar perfil',
            onPressed: _carregando ? null : _carregarPerfil,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _construirConteudo(),
    );
  }

  Widget _construirConteudo() {
    if (_carregando) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_erro != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 50,
                color: Colors.red,
              ),
              const SizedBox(height: 12),
              Text(
                _erro!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _carregarPerfil,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    final perfil = _perfil!;

    final localizacao = [
      perfil.municipio,
      perfil.uf,
    ].where((item) => item != null && item.isNotEmpty).join(' - ');

    return RefreshIndicator(
      onRefresh: _carregarPerfil,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _construirFoto(),
                  const SizedBox(height: 16),
                  Text(
                    perfil.nome,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 10),
                  Chip(
                    avatar: Icon(
                      Icons.circle,
                      color: _corSituacao(perfil.situacao),
                      size: 12,
                    ),
                    label: Text(
                      _textoSituacao(perfil.situacao),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Informações profissionais',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _informacao(
                    icone: Icons.location_on_outlined,
                    titulo: 'Localização',
                    valor: localizacao.isEmpty ? 'Não informado' : localizacao,
                  ),
                  const Divider(),
                  _informacao(
                    icone: Icons.phone_outlined,
                    titulo: 'WhatsApp',
                    valor: perfil.whatsappE164 ?? 'Não informado',
                  ),
                  const Divider(),
                  _informacao(
                    icone: Icons.description_outlined,
                    titulo: 'Descrição',
                    valor: perfil.descricao?.isNotEmpty == true
                        ? perfil.descricao!
                        : 'Nenhuma descrição cadastrada.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Minhas especialidades',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 10),
          if (perfil.categorias.isEmpty)
            const Text('Nenhuma especialidade cadastrada.')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: perfil.categorias.map((categoria) {
                return Chip(
                  avatar: const Icon(
                    Icons.handyman_outlined,
                    size: 17,
                  ),
                  label: Text(categoria.nome),
                );
              }).toList(),
            ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _carregarPerfil,
            icon: const Icon(Icons.sync),
            label: const Text('Sincronizar com o servidor'),
          ),
        ],
      ),
    );
  }
}
