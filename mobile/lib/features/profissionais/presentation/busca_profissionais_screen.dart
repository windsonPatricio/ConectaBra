import 'package:flutter/material.dart';

import '../../../core/config/api_config.dart';
import '../data/busca_profissionais_service.dart';
import '../domain/categoria_servico.dart';
import '../domain/profissional_publico.dart';

import 'detalhe_profissional_screen.dart';

class BuscaProfissionaisScreen extends StatefulWidget {
  const BuscaProfissionaisScreen({super.key});

  @override
  State<BuscaProfissionaisScreen> createState() =>
      _BuscaProfissionaisScreenState();
}

class _BuscaProfissionaisScreenState extends State<BuscaProfissionaisScreen> {
  final _service = BuscaProfissionaisService();

  final _municipioController = TextEditingController();
  final _ufController = TextEditingController();

  List<CategoriaServico> _categorias = [];

  PaginaProfissionais? _resultado;

  String _categoriaSelecionada = '';

  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _inicializar();
  }

  @override
  void dispose() {
    _municipioController.dispose();
    _ufController.dispose();
    _service.close();
    super.dispose();
  }

  Future<void> _inicializar() async {
    try {
      final categorias = await _service.listarCategorias();

      final resultado = await _service.buscar();

      if (!mounted) return;

      setState(() {
        _categorias = categorias;
        _resultado = resultado;
        _carregando = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _erro = 'Não foi possível carregar a busca de profissionais.';
        _carregando = false;
      });
    }
  }

  Future<void> _buscar({int pagina = 0}) async {
    FocusScope.of(context).unfocus();

    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final resultado = await _service.buscar(
        municipio: _municipioController.text.trim(),
        uf: _ufController.text.trim(),
        categoria: _categoriaSelecionada.isEmpty ? null : _categoriaSelecionada,
        pagina: pagina,
        tamanho: 10,
      );

      if (!mounted) return;

      setState(() {
        _resultado = resultado;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _erro = 'Não foi possível realizar a busca. Tente novamente.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  void _limparFiltros() {
    _municipioController.clear();
    _ufController.clear();

    setState(() {
      _categoriaSelecionada = '';
    });

    _buscar();
  }

  Widget _campoFoto(ProfissionalPublico profissional) {
    final url = ApiConfig.resolverUrlImagem(
      profissional.fotoUrl,
    );

    if (url.isEmpty) {
      return CircleAvatar(
        radius: 38,
        backgroundColor: Colors.blueGrey.shade100,
        child: const Icon(
          Icons.person,
          size: 42,
          color: Colors.blueGrey,
        ),
      );
    }

    return ClipOval(
      child: Image.network(
        url,
        width: 76,
        height: 76,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return CircleAvatar(
            radius: 38,
            backgroundColor: Colors.blueGrey.shade100,
            child: const Icon(
              Icons.person,
              size: 42,
              color: Colors.blueGrey,
            ),
          );
        },
      ),
    );
  }

  Widget _cartaoProfissional(ProfissionalPublico profissional) {
    final localizacao = [
      profissional.municipio,
      profissional.uf,
    ].where((item) => item != null && item.isNotEmpty).join(' - ');

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => DetalheProfissionalScreen(
                profissionalId: profissional.id,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _campoFoto(profissional),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profissional.nome,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            localizacao.isEmpty
                                ? 'Localização não informada'
                                : localizacao,
                            style: const TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (profissional.descricao?.isNotEmpty == true) ...[
                      const SizedBox(height: 8),
                      Text(
                        profissional.descricao!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Ver perfil completo',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.arrow_forward, size: 16),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _construirFiltros() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Encontre o profissional ideal',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _municipioController,
              decoration: const InputDecoration(
                labelText: 'Município',
                hintText: 'Ex.: Caicó',
                prefixIcon: Icon(Icons.location_city),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ufController,
              maxLength: 2,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Estado (UF)',
                hintText: 'Ex.: RN',
                prefixIcon: Icon(Icons.map_outlined),
                counterText: '',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey(_categoriaSelecionada),
              initialValue: _categoriaSelecionada,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Especialidade',
                prefixIcon: Icon(Icons.handyman_outlined),
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text('Todas as especialidades'),
                ),
                ..._categorias.map((categoria) {
                  return DropdownMenuItem(
                    value: categoria.nome,
                    child: Text(categoria.nome),
                  );
                }),
              ],
              onChanged: (valor) {
                setState(() {
                  _categoriaSelecionada = valor ?? '';
                });
              },
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _carregando ? null : () => _buscar(),
                    icon: const Icon(Icons.search),
                    label: const Text('Buscar'),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: _carregando ? null : _limparFiltros,
                  child: const Text('Limpar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirResultados() {
    if (_erro != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(
                Icons.error_outline,
                size: 45,
                color: Colors.red,
              ),
              const SizedBox(height: 12),
              Text(
                _erro!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => _buscar(),
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    if (_resultado == null) {
      return const SizedBox.shrink();
    }

    final resultado = _resultado!;

    if (resultado.content.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            Icon(
              Icons.search_off,
              size: 55,
              color: Colors.grey,
            ),
            SizedBox(height: 12),
            Text(
              'Nenhum profissional encontrado.',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Experimente alterar os filtros da pesquisa.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${resultado.totalElementos} profissional(is) encontrado(s)',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 14),
        ...resultado.content.map(_cartaoProfissional),
        if (resultado.totalPaginas > 1) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: resultado.temAnterior
                    ? () => _buscar(
                          pagina: resultado.pagina - 1,
                        )
                    : null,
                icon: const Icon(Icons.chevron_left),
                label: const Text('Anterior'),
              ),
              Text(
                'Página ${resultado.pagina + 1} de ${resultado.totalPaginas}',
              ),
              OutlinedButton.icon(
                onPressed: resultado.temProxima
                    ? () => _buscar(
                          pagina: resultado.pagina + 1,
                        )
                    : null,
                icon: const Icon(Icons.chevron_right),
                label: const Text('Próxima'),
              ),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buscar profissionais'),
      ),
      body: _carregando && _resultado == null
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : RefreshIndicator(
              onRefresh: () => _buscar(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  _construirFiltros(),
                  const SizedBox(height: 24),
                  if (_carregando) const LinearProgressIndicator(),
                  const SizedBox(height: 12),
                  _construirResultados(),
                ],
              ),
            ),
    );
  }
}
