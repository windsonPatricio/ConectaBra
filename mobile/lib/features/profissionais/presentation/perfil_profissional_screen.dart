import 'package:flutter/material.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../data/profissional_perfil_service.dart';
import '../domain/perfil_profissional.dart';
import 'editar_perfil_profissional_screen.dart';

import '../../../core/theme/app_theme.dart';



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
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icone,
              color: AppTheme.teal,
              size: 21,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    color: AppTheme.textPrimary,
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 42,
            height: 42,
            child: CircularProgressIndicator(
              color: AppTheme.teal,
              strokeWidth: 3,
            ),
          ),
          SizedBox(height: 16),
          Text(
            'Carregando seu perfil...',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

    if (_erro != null) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(50),
                ),
                child: const Icon(
                  Icons.cloud_off_outlined,
                  color: AppTheme.error,
                  size: 38,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Não foi possível carregar seu perfil',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _erro!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _carregarPerfil,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tentar novamente'),
                ),
              ),
            ],
          ),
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
          Container(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.navy,
                  AppTheme.primary,
                ],
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22123449),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppTheme.gold,
                    shape: BoxShape.circle,
                  ),
                  child: _construirFoto(),
                ),
                const SizedBox(height: 18),

                Text(
                  perfil.nome,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 15),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: _corSituacao(perfil.situacao).withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: _corSituacao(perfil.situacao).withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.circle,
                        color: _corSituacao(perfil.situacao),
                        size: 11,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _textoSituacao(perfil.situacao),
                        style: TextStyle(
                          color: _corSituacao(perfil.situacao),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),

                if (localizacao.isNotEmpty) ...[
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: Color(0xCCFFFFFF),
                        size: 19,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          localizacao,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Informações profissionais',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              children: [
                _informacao(
                  icone: Icons.location_on_outlined,
                  titulo: 'Localização',
                  valor: localizacao.isEmpty
                      ? 'Não informado'
                      : localizacao,
                ),
                const Divider(color: AppTheme.border, height: 1),
                _informacao(
                  icone: Icons.phone_outlined,
                  titulo: 'WhatsApp',
                  valor: perfil.whatsappE164 ?? 'Não informado',
                ),
                const Divider(color: AppTheme.border, height: 1),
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
          const SizedBox(height: 22),
          const Text(
            'Minhas especialidades',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),

          const SizedBox(height: 10),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.border),
            ),
            child: perfil.categorias.isEmpty
                ? const Text(
                    'Nenhuma especialidade cadastrada.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  )
                : Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: perfil.categorias.map((categoria) {
                      return Chip(
                        avatar: const Icon(
                          Icons.handyman_outlined,
                          size: 17,
                          color: AppTheme.teal,
                        ),
                        label: Text(
                          categoria.nome,
                          style: const TextStyle(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                        backgroundColor: AppTheme.background,
                        side: const BorderSide(color: AppTheme.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 52),
                foregroundColor: AppTheme.primary,
                side: const BorderSide(color: AppTheme.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _carregando ? null : _carregarPerfil,
              icon: const Icon(Icons.sync),
              label: const Text(
                'Sincronizar com o servidor',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
