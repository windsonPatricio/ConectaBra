import 'package:flutter/material.dart';

import '../../profissionais/presentation/perfil_profissional_screen.dart';
import '../../profissionais/presentation/busca_profissionais_screen.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/login_screen.dart';

import '../../auth/domain/usuario_autenticado.dart';
import '../../solicitacoes/presentation/minhas_solicitacoes_screen.dart';

import '../../notificacoes/data/notificacoes_service.dart';
import '../../notificacoes/presentation/notificacoes_screen.dart';
import '../../../core/theme/app_theme.dart';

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

  Widget _cartaoAtalho({
    required IconData icone,
    required String titulo,
    required String descricao,
    required VoidCallback onTap,
    required Color cor,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 13),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0xFFE2E8ED)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: cor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icone,
                  color: cor,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        color: Color(0xFF123449),
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      descricao,
                      style: const TextStyle(
                        color: Color(0xFF71818E),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right,
                color: Color(0xFF174E62),
              ),
            ],
          ),
        ),
      ),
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
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
        children: [
          // Banner principal da marca.
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF123449),
                  Color(0xFF174E62),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF123449).withValues(alpha: 0.14),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8A94A),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'C',
                        style: TextStyle(
                          color: Color(0xFF123449),
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'CONECTAOBRA',
                      style: TextStyle(
                        color: Color(0xFFF2C477),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 23),
                Text(
                  widget.usuario.tipo == 'PROFISSIONAL'
                      ? 'Olá, ${widget.usuario.nome}!'
                      : widget.usuario.tipo == 'CLIENTE'
                          ? 'Sua obra começa aqui!'
                          : 'Bem-vindo ao ConectaObra!',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  widget.usuario.tipo == 'PROFISSIONAL'
                      ? 'Gerencie suas informações e acompanhe sua atuação profissional.'
                      : widget.usuario.tipo == 'CLIENTE'
                          ? 'Construção, reformas e manutenção em um só lugar.'
                          : 'Sua conta está identificada como administrativa.',
                  style: const TextStyle(
                    color: Color(0xFFD5E7EB),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 15),
                Align(
                  alignment: Alignment.centerRight,
                  child: Icon(
                    widget.usuario.tipo == 'PROFISSIONAL'
                        ? Icons.handyman_outlined
                        : widget.usuario.tipo == 'CLIENTE'
                            ? Icons.home_repair_service_outlined
                            : Icons.admin_panel_settings_outlined,
                    color: const Color(0xFFE8A94A),
                    size: 38,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 27),

          Text(
            'Acesso rápido',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: const Color(0xFF123449),
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'Escolha uma opção para continuar.',
            style: TextStyle(
              color: Color(0xFF71818E),
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 17),

          
          if (widget.usuario.tipo == 'CLIENTE') ...[
            const Text(
              'O que você procura hoje?',
              style: TextStyle(
                color: AppTheme.navy,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 13),

            // Campo visual de busca que direciona para a busca real.
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  _abrirTela(const BuscaProfissionaisScreen());
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2F0F3),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.search,
                          color: AppTheme.teal,
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Buscar serviços ou profissionais',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color: AppTheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Acompanhe seus serviços',
              style: TextStyle(
                color: AppTheme.navy,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 13),

            _cartaoAtalho(
              icone: Icons.assignment_outlined,
              titulo: 'Minhas solicitações',
              descricao: 'Acompanhe os serviços solicitados e suas atualizações.',
              cor: const Color(0xFFBA8227),
              onTap: () {
                _abrirTela(const MinhasSolicitacoesScreen());
              },
            ),

            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3DC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFF2D9AD),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.star_outline,
                    color: Color(0xFFBA8227),
                    size: 27,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Sua avaliação ajuda outros clientes a encontrarem bons profissionais.',
                      style: TextStyle(
                        color: Color(0xFF654E29),
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],


          if (widget.usuario.tipo == 'PROFISSIONAL') ...[
            _cartaoAtalho(
              icone: Icons.assignment_outlined,
              titulo: 'Solicitações recebidas',
              descricao: 'Acompanhe os pedidos de serviço enviados pelos clientes.',
              cor: const Color(0xFF3769AC),
              onTap: () {
                _abrirTela(const MinhasSolicitacoesScreen());
              },
            ),

            _cartaoAtalho(
              icone: Icons.account_circle_outlined,
              titulo: 'Meu perfil profissional',
              descricao: 'Consulte seus dados, especialidades e situação da aprovação.',
              cor: const Color(0xFFBA8227),
              onTap: () {
                _abrirTela(const PerfilProfissionalScreen());
              },
            ),
          ],

          if (widget.usuario.tipo == 'ADMIN')
            _cartaoAtalho(
              icone: Icons.admin_panel_settings_outlined,
              titulo: 'Conta administrativa',
              descricao: 'Utilize o painel web para administrar a plataforma.',
              cor: const Color(0xFF24758A),
              onTap: () {},
            ),

          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3DC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFF2D9AD),
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.handshake_outlined,
                  color: Color(0xFF9B762F),
                  size: 25,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Conectando pessoas, profissionais e oportunidades.',
                    style: TextStyle(
                      color: Color(0xFF654E29),
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),

    );
  }
}
