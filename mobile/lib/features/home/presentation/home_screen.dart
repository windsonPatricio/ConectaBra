import 'package:flutter/material.dart';

import '../../profissionais/presentation/perfil_profissional_screen.dart';
import '../../profissionais/presentation/busca_profissionais_screen.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/login_screen.dart';

import '../../auth/domain/usuario_autenticado.dart';
import '../../solicitacoes/presentation/minhas_solicitacoes_screen.dart';

import '../../notificacoes/data/notificacoes_service.dart';
import '../../notificacoes/presentation/notificacoes_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.usuario,
  });

  final UsuarioAutenticado usuario;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver {

  final NotificacoesService _notificacoesService =
      NotificacoesService();
  final AuthService _authService = AuthService();
  int _naoLidas = 0;
  bool _atualizandoContagem = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _atualizarContagem();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notificacoesService.close();

    _notificacoesService.close();
    _authService.close();

    super.dispose();
  }

  // Atualiza o contador de notificações.
  Future<void> _atualizarContagem() async {
    if (_atualizandoContagem) return;

    _atualizandoContagem = true;

    try {
      final quantidade =
          await _notificacoesService.contarNaoLidas();

      if (!mounted) return;

      setState(() {
        _naoLidas = quantidade;
      });
    } catch (_) {
      // Mantém o último contador conhecido.
    } finally {
      _atualizandoContagem = false;
    }
  }

  // Atualiza o contador quando o aplicativo retorna ao primeiro plano.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _atualizarContagem();
    }
  }

  Future<void> _sair() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair da conta'),
        content: const Text(
          'Tem certeza de que deseja encerrar sua sessão?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );

    if (!mounted || confirmar != true) return;

    try {
      await _authService.logout();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil<void>(
        MaterialPageRoute<void>(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível encerrar a sessão. Tente novamente.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Abre uma tela e atualiza as notificações quando retornar.
  Future<void> _abrirTela(Widget tela) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => tela,
      ),
    );

    if (!mounted) return;

    await _atualizarContagem();
  }

  // Abre a central de notificações.
  Future<void> _abrirNotificacoes() async {
    await _abrirTela(
      const NotificacoesScreen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ConectaObra'),
        actions: [
          IconButton(
            tooltip: 'Notificações',
            onPressed: _abrirNotificacoes,
            icon: Badge(
              backgroundColor: Colors.red,
              isLabelVisible: _naoLidas > 0,
              label: Text(
                _naoLidas > 99
                    ? '99+'
                    : '$_naoLidas',
              ),
              child: const Icon(
                Icons.notifications_outlined,
                size: 27,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sair da conta',
            onPressed: _sair,
            icon: const Icon(
              Icons.logout_outlined,
              size: 25,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            widget.usuario.tipo == 'PROFISSIONAL'
                ? 'Olá, ${widget.usuario.nome}!'
                : widget.usuario.tipo == 'CLIENTE'
                    ? 'Encontre profissionais para sua obra'
                    : 'Bem-vindo ao ConectaObra',
            style: Theme.of(context).textTheme.headlineSmall,
          ),

          const SizedBox(height: 8),

          Text(
            widget.usuario.tipo == 'PROFISSIONAL'
                ? 'Gerencie suas informações e acompanhe sua atuação profissional.'
                : widget.usuario.tipo == 'CLIENTE'
                    ? 'Construção, reformas e manutenção em um só lugar.'
                    : 'Sua conta está identificada como administrativa.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),

          const SizedBox(height: 24),

          if (widget.usuario.tipo == 'CLIENTE') ...[
            const TextField(
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Qual serviço você procura?',
              ),
            ),

            const SizedBox(height: 16),

            Card(
              child: ListTile(
                leading: const Icon(Icons.construction),
                title: const Text('Buscar profissionais'),
                subtitle: const Text(
                  'Encontre por categoria e localização.',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  _abrirTela(
                    const BuscaProfissionaisScreen(),
                  );
                },
              ),
            ),

            Card(
              child: ListTile(
                leading: const Icon(Icons.assignment_outlined),
                title: const Text('Minhas solicitações'),
                subtitle: const Text(
                  'Acompanhe os serviços solicitados.',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  _abrirTela(
                    const MinhasSolicitacoesScreen(),
                  );
                },
              ),
            ),
          ],

          if (widget.usuario.tipo == 'PROFISSIONAL') ...[
            Card(
            child: ListTile(
              leading: const Icon(Icons.assignment_outlined),
              title: const Text('Solicitações recebidas'),
              subtitle: const Text(
                'Acompanhe os pedidos de serviço enviados pelos clientes.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                _abrirTela(
                  const MinhasSolicitacoesScreen(),
                );
              },
            ),
          ),

          // Perfil profissional.
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_circle_outlined),
              title: const Text('Meu perfil profissional'),
              subtitle: const Text(
                'Consulte seus dados, especialidades e situação da aprovação.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                _abrirTela(
                  const PerfilProfissionalScreen(),
                );
              },
            ),
          ),
        ],
          
          if (widget.usuario.tipo == 'ADMIN')
            const Card(
              child: ListTile(
                leading: Icon(Icons.admin_panel_settings_outlined),
                title: Text('Conta administrativa'),
                subtitle: Text(
                  'Utilize o painel web para administrar a plataforma.',
                ),
              ),
            ),

          const SizedBox(height: 24),

          Text(
            'ConectaObra',
            style: Theme.of(context).textTheme.labelLarge,
          ),

          const Text(
            'Conectando pessoas, profissionais e oportunidades.',
          ),
        ],
      ),
    );
  }
}