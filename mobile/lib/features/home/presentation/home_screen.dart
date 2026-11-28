import 'package:flutter/material.dart';

import '../../profissionais/presentation/perfil_profissional_screen.dart';
import '../../profissionais/presentation/busca_profissionais_screen.dart';

import '../../solicitacoes/presentation/minhas_solicitacoes_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ConectaObra'),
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
          Card(
            child: ListTile(
              leading: const Icon(Icons.construction),
              title: const Text('Buscar profissionais'),
              subtitle: const Text(
                'Encontre por categoria e localização.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const BuscaProfissionaisScreen(),
                  ),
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
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const MinhasSolicitacoesScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_circle_outlined),
              title: const Text('Meu perfil profissional'),
              subtitle: const Text(
                'Consulte seus dados e especialidades.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const PerfilProfissionalScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Estrutura inicial do MVP',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const Text(
            'As telas de solicitações, avaliações e busca '
            'serão implementadas nas próximas etapas.',
          ),
        ],
      ),
    );
  }
}
