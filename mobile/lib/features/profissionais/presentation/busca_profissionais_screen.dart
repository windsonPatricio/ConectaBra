import 'package:flutter/material.dart';

import '../../../core/config/api_config.dart';
import '../data/busca_profissionais_service.dart';
import '../domain/categoria_servico.dart';
import '../domain/profissional_publico.dart';

import 'detalhe_profissional_screen.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/network/localidades_service.dart';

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
  final _localidadesService = LocalidadesService();

  List<CategoriaServico> _categorias = [];
  List<EstadoBrasil> _estados = [];
  List<MunicipioBrasil> _municipios = [];

  PaginaProfissionais? _resultado;

  String _categoriaSelecionada = '';
  bool _carregandoMunicipios = false;
  bool _carregando = true;
  String? _erro;
  String? _erroLocalidades;
  int? _estadoSelecionadoId;

  @override
  void initState() {
    super.initState();
    _inicializar();
    _carregarEstados();
  }

  @override
  void dispose() {
    _municipioController.dispose();
    _ufController.dispose();
    _service.close();
    _localidadesService.close();
    super.dispose();
  }

  Future<void> _selecionarEstado(int? id) async {
    if (id == null) return;

    final estado = _estados.firstWhere(
      (item) => item.id == id,
    );

    setState(() {
      _estadoSelecionadoId = estado.id;
      _ufController.text = estado.sigla;

      _municipioController.clear();
      _municipios = [];

      _carregandoMunicipios = true;
      _erroLocalidades = null;
    });

    try {
      final municipios = await _localidadesService.listarMunicipios(
        estado.id,
      );

      if (!mounted) return;

      setState(() {
        _municipios = municipios;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _erroLocalidades =
            'Não foi possível carregar os municípios deste estado.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _carregandoMunicipios = false;
        });
      }
    }
  }

  Future<void> _carregarEstados() async {
    try {
      final estados = await _localidadesService.listarEstados();

      if (!mounted) return;

      setState(() {
        _estados = estados;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _erroLocalidades =
            'Não foi possível carregar os estados. Verifique sua conexão.';
      });
    }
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
      _estadoSelecionadoId = null;
      _municipios = [];
      _erroLocalidades = null;
    });

    _buscar();
  }

  Widget _fotoPadrao() {
    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: AppTheme.background,
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.border),
      ),
      child: const Icon(
        Icons.person_outline,
        size: 38,
        color: AppTheme.teal,
      ),
    );
  }

  Widget _campoFoto(ProfissionalPublico profissional) {
    final url = ApiConfig.resolverUrlImagem(
      profissional.fotoUrl,
    );

    if (url.isEmpty) {
      return _fotoPadrao();
    }

    return ClipOval(
      child: Image.network(
        url,
        width: 76,
        height: 76,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fotoPadrao(),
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
      color: AppTheme.surface,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppTheme.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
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
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profissional.nome,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 17,
                          color: AppTheme.teal,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            localizacao.isEmpty
                                ? 'Localização não informada'
                                : localizacao,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (profissional.descricao?.isNotEmpty == true) ...[
                      const SizedBox(height: 9),
                      Text(
                        profissional.descricao!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Ver perfil completo',
                            style: TextStyle(
                              color: AppTheme.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 5),
                          Icon(
                            Icons.arrow_forward,
                            size: 15,
                            color: AppTheme.primary,
                          ),
                        ],
                      ),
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
    InputDecoration decoracaoFiltro({
      required String label,
      String? hint,
      required IconData icone,
      bool esconderContador = false,
    }) {
      return InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(
          icone,
          color: AppTheme.teal,
        ),
        filled: true,
        fillColor: AppTheme.background,
        counterText: esconderContador ? '' : null,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppTheme.teal,
            width: 1.5,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.filter_list,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Encontre o profissional ideal',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Filtre por localização e especialidade.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // SELEÇÃO DO ESTADO
          DropdownButtonFormField<int>(
            key: ValueKey(_estadoSelecionadoId),
            initialValue: _estadoSelecionadoId,
            isExpanded: true,
            decoration: decoracaoFiltro(
              label: 'Estado',
              hint: 'Selecione seu estado',
              icone: Icons.map_outlined,
            ),
            items: _estados.map((estado) {
              return DropdownMenuItem<int>(
                value: estado.id,
                child: Text('${estado.nome} (${estado.sigla})'),
              );
            }).toList(),
            onChanged: _carregando || _estados.isEmpty
                ? null
                : _selecionarEstado,
          ),

          const SizedBox(height: 13),

          // SELEÇÃO DO MUNICÍPIO
          DropdownButtonFormField<String>(
            key: ValueKey(
              '$_estadoSelecionadoId-${_municipioController.text}',
            ),
            initialValue: _municipios.any(
              (item) => item.nome == _municipioController.text.trim(),
            )
                ? _municipioController.text.trim()
                : null,
            isExpanded: true,
            decoration: decoracaoFiltro(
              label: 'Município',
              hint: _carregandoMunicipios
                  ? 'Carregando municípios...'
                  : _estadoSelecionadoId == null
                      ? 'Selecione primeiro o estado'
                      : 'Selecione seu município',
              icone: Icons.location_city,
            ),
            items: _municipios.map((municipio) {
              return DropdownMenuItem<String>(
                value: municipio.nome,
                child: Text(municipio.nome),
              );
            }).toList(),
            onChanged: _carregando ||
                    _carregandoMunicipios ||
                    _estadoSelecionadoId == null
                ? null
                : (valor) {
                    setState(() {
                      _municipioController.text = valor ?? '';
                    });
                  },
          ),

          if (_erroLocalidades != null) ...[
            const SizedBox(height: 8),
            Text(
              _erroLocalidades!,
              style: const TextStyle(
                color: AppTheme.error,
                fontSize: 12,
              ),
            ),
          ],

          const SizedBox(height: 13),

          DropdownButtonFormField<String>(
            key: ValueKey(_categoriaSelecionada),
            initialValue: _categoriaSelecionada,
            isExpanded: true,
            decoration: decoracaoFiltro(
              label: 'Especialidade',
              icone: Icons.handyman_outlined,
            ),
            items: [
              const DropdownMenuItem<String>(
                value: '',
                child: Text('Todas as especialidades'),
              ),
              ..._categorias.map((categoria) {
                return DropdownMenuItem<String>(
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

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  onPressed: _carregando ? null : () => _buscar(),
                  icon: const Icon(Icons.search),
                  label: const Text('Buscar'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 50),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: _carregando ? null : _limparFiltros,
                child: const Text('Limpar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _construirResultados() {
    if (_erro != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: AppTheme.error,
            ),
            const SizedBox(height: 12),
            const Text(
              'Não foi possível carregar os resultados',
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
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _carregando ? null : () => _buscar(),
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }

    if (_resultado == null) {
      return const SizedBox.shrink();
    }

    final resultado = _resultado!;

    if (resultado.content.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 36,
        ),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.background,
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Icon(
                Icons.search_off,
                size: 38,
                color: AppTheme.teal,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Nenhum profissional encontrado',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Experimente alterar o município, o estado ou a especialidade.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _carregando ? null : _limparFiltros,
              icon: const Icon(Icons.filter_alt_off_outlined),
              label: const Text('Limpar filtros'),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.groups_outlined,
                  color: AppTheme.primary,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${resultado.totalElementos} profissional(is)',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Encontrados para sua busca',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        ...resultado.content.map(_cartaoProfissional),

        if (resultado.totalPaginas > 1) ...[
          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: resultado.temAnterior && !_carregando
                      ? () => _buscar(
                            pagina: resultado.pagina - 1,
                          )
                      : null,
                  icon: const Icon(Icons.chevron_left),
                  label: const Text('Anterior'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: resultado.temProxima && !_carregando
                      ? () => _buscar(
                            pagina: resultado.pagina + 1,
                          )
                      : null,
                  icon: const Icon(Icons.chevron_right),
                  label: const Text('Próxima'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Center(
            child: Text(
              'Página ${resultado.pagina + 1} de ${resultado.totalPaginas}',
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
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
