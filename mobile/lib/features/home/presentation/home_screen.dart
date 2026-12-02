import 'package:flutter/material.dart';

import '../../profissionais/presentation/perfil_profissional_screen.dart';
import '../../profissionais/presentation/busca_profissionais_screen.dart';

import '../../solicitacoes/presentation/minhas_solicitacoes_screen.dart';

import '../../notificacoes/data/notificacoes_service.dart';
import '../../notificacoes/presentation/notificacoes_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver {

  final NotificacoesService _notificacoesService =
      NotificacoesService();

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
          const SizedBox(width: 8),
        ],
      ),

      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Encontre profissionais para sua obra',
            style: Theme.of(context).textTheme.headlineSmall,
          ),

          const SizedBox(height: 8),

          Text(
            'Construção, reformas e manutenção em um só lugar.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),

          const SizedBox(height: 24),

          const TextField(
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Qual serviço você procura?',
            ),
          ),

          const SizedBox(height: 16),

          // Buscar profissionais.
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

          // Minhas solicitações.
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

          const SizedBox(height: 8),

          // Perfil profissional.
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_circle_outlined),
              title: const Text('Meu perfil profissional'),
              subtitle: const Text(
                'Consulte seus dados e especialidades.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                _abrirTela(
                  const PerfilProfissionalScreen(),
                );
              },
            ),
          ),

          const SizedBox(height: 24),

          Text(
            'ConectaObra',
            style: Theme.of(context).textTheme.labelLarge,
          ),

          const Text(
            'Acompanhe profissionais, solicitações, avaliações '
            'e atualizações dos seus serviços.',
          ),
        ],
      ),
    );
  }
}