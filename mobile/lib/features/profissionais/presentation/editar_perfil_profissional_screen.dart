import 'package:flutter/material.dart';

import '../data/profissional_perfil_service.dart';
import '../domain/perfil_profissional.dart';
import '../domain/categoria_servico.dart';

import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import '../../../core/config/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/network/localidades_service.dart';

class EditarPerfilProfissionalScreen extends StatefulWidget {
  const EditarPerfilProfissionalScreen({
    super.key,
    required this.perfil,
  });

  final PerfilProfissional perfil;

  @override
  State<EditarPerfilProfissionalScreen> createState() =>
      _EditarPerfilProfissionalScreenState();
}

class _EditarPerfilProfissionalScreenState
    extends State<EditarPerfilProfissionalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = ProfissionalPerfilService();
  final _localidadesService = LocalidadesService();

  late final TextEditingController _descricaoController;
  late final TextEditingController _whatsappController;
  late final TextEditingController _municipioController;
  late final TextEditingController _ufController;

  List<CategoriaServico> _categorias = [];
  List<EstadoBrasil> _estados = [];
  List<MunicipioBrasil> _municipios = [];
  final Set<String> _categoriasSelecionadas = {};

  final ImagePicker _imagePicker = ImagePicker();

  Uint8List? _imagemSelecionada;
  int? _estadoSelecionadoId;
  String? _nomeImagemSelecionada;
  String? _erroLocalidades;
  String? _fotoUrlAtual;

  bool _enviandoFoto = false;
  bool _carregando = true;
  bool _salvando = false;
  bool _carregandoMunicipios = false;

  String? _erro;

  @override
  void initState() {
    super.initState();

    _descricaoController =
        TextEditingController(text: widget.perfil.descricao ?? '');

    final telefoneSalvo = widget.perfil.whatsappE164?.trim() ?? '';

    final telefoneSemPrefixo = telefoneSalvo.startsWith('+55')
        ? telefoneSalvo.substring(3)
        : telefoneSalvo.replaceFirst(RegExp(r'^\+'), '');

    _whatsappController = TextEditingController(
      text: telefoneSemPrefixo,
    );

    _municipioController =
        TextEditingController(text: widget.perfil.municipio ?? '');

    _ufController = TextEditingController(text: widget.perfil.uf ?? '');

    _categoriasSelecionadas.addAll(
      widget.perfil.categorias.map((categoria) => categoria.id),
    );

    _fotoUrlAtual = widget.perfil.fotoUrl;

    _carregarCategorias();
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    _whatsappController.dispose();
    _municipioController.dispose();
    _ufController.dispose();
    _service.close();
    _localidadesService.close();

    super.dispose();
  }

  Future<void> _carregarCategorias() async {
    try {
      final categorias = await _service.listarCategorias();

      var estados = <EstadoBrasil>[];
      var municipios = <MunicipioBrasil>[];

      int? estadoId;
      String? erroLocalidades;

      try {
        estados = await _localidadesService.listarEstados();

        final ufAtual = _ufController.text.trim().toUpperCase();

        for (final estado in estados) {
          if (estado.sigla == ufAtual) {
            estadoId = estado.id;
            break;
          }
        }

        if (estadoId != null) {
          municipios = await _localidadesService.listarMunicipios(
            estadoId,
          );

          final municipioAtual = _municipioController.text.trim();

          final municipioExiste = municipios.any(
            (item) =>
                item.nome.toLowerCase() == municipioAtual.toLowerCase(),
          );

          if (municipioAtual.isNotEmpty && !municipioExiste) {
            municipios.insert(
              0,
              MunicipioBrasil(
                id: -1,
                nome: municipioAtual,
              ),
            );
          }
        } else {
          _ufController.clear();
          _municipioController.clear();
        }
      } catch (_) {
        erroLocalidades =
            'Não foi possível carregar estados e municípios. '
            'Verifique sua conexão.';
      }

      if (!mounted) return;

      setState(() {
        _categorias = categorias.where((c) => c.ativa).toList();
        _estados = estados;
        _municipios = municipios;
        _estadoSelecionadoId = estadoId;
        _erroLocalidades = erroLocalidades;
        _carregando = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _erro = 'Não foi possível carregar as categorias.';
        _carregando = false;
      });
    }
  }

  Future<void> _selecionarFoto(ImageSource origem) async {
    try {
      final imagem = await _imagePicker.pickImage(
        source: origem,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );

      if (imagem == null) return;

      final bytes = await imagem.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception('A imagem selecionada está vazia.');
      }

      if (bytes.length > 5 * 1024 * 1024) {
        throw Exception('A imagem deve ter no máximo 5 MB.');
      }

      final extensao = imagem.name.split('.').last.toLowerCase();

      if (!['jpg', 'jpeg', 'png', 'webp'].contains(extensao)) {
        throw Exception('Formato não permitido. Use JPG, PNG ou WEBP.');
      }

      if (!mounted) return;

      setState(() {
        _imagemSelecionada = bytes;
        _nomeImagemSelecionada = imagem.name;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Não foi possível selecionar a imagem: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _enviarFoto() async {
    if (_imagemSelecionada == null || _nomeImagemSelecionada == null) {
      return;
    }

    setState(() {
      _enviandoFoto = true;
    });

    try {
      final perfilAtualizado = await _service.atualizarFoto(
        bytes: _imagemSelecionada!,
        nomeArquivo: _nomeImagemSelecionada!,
      );

      if (!mounted) return;

      setState(() {
        _fotoUrlAtual = perfilAtualizado.fotoUrl;
        _imagemSelecionada = null;
        _nomeImagemSelecionada = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto de perfil atualizada com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao enviar fotografia: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _enviandoFoto = false;
        });
      }
    }
  }

  void _alternarCategoria(String id, bool selecionada) {
    setState(() {
      if (selecionada) {
        _categoriasSelecionadas.add(id);
      } else {
        _categoriasSelecionadas.remove(id);
      }
    });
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

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final telefoneLocal =
        _whatsappController.text.replaceAll(RegExp(r'\D'), '');

    final whatsappCompleto = telefoneLocal.isEmpty ? '' : '+55$telefoneLocal';

    setState(() {
      _salvando = true;
    });

    try {
      final perfilAtualizado = await _service.atualizarPerfil(
        descricao: _descricaoController.text.trim(),
        whatsappE164: whatsappCompleto,
        municipio: _municipioController.text.trim(),
        uf: _ufController.text.trim().toUpperCase(),
        categoriasIds: _categoriasSelecionadas.toList(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perfil atualizado com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop(perfilAtualizado);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao atualizar perfil: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _salvando = false;
        });
      }
    }
  }

  Widget _construirSecaoFoto() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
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
                  Icons.camera_alt_outlined,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Foto de perfil',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Sua identidade profissional',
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

          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: AppTheme.gold,
              shape: BoxShape.circle,
            ),
            child: _construirFotoPerfil(),
          ),

          const SizedBox(height: 12),

          Text(
            _imagemSelecionada != null
                ? 'Prévia da nova fotografia'
                : 'Sua fotografia profissional',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),

          const SizedBox(height: 20),

          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  foregroundColor: AppTheme.primary,
                  side: const BorderSide(color: AppTheme.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _enviandoFoto || _salvando
                    ? null
                    : () => _selecionarFoto(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galeria'),
              ),

              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  foregroundColor: AppTheme.primary,
                  side: const BorderSide(color: AppTheme.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _enviandoFoto || _salvando
                    ? null
                    : () => _selecionarFoto(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Câmera'),
              ),
            ],
          ),

          if (_imagemSelecionada != null) ...[
            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 50),
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: _enviandoFoto ? null : _enviarFoto,
                icon: _enviandoFoto
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.cloud_upload_outlined),
                label: Text(
                  _enviandoFoto
                      ? 'Enviando fotografia...'
                      : 'Enviar nova fotografia',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 14),

          const Text(
            'Formatos JPG, PNG ou WEBP. Tamanho máximo: 5 MB.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirFotoPerfil() {
    if (_imagemSelecionada != null) {
      return ClipOval(
        child: Image.memory(
          _imagemSelecionada!,
          width: 120,
          height: 120,
          fit: BoxFit.cover,
        ),
      );
    }

    final url = ApiConfig.resolverUrlImagem(_fotoUrlAtual);

    if (url.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          url,
          width: 120,
          height: 120,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) {
            return _fotoPadrao();
          },
        ),
      );
    }

    return _fotoPadrao();
  }

  Widget _fotoPadrao() {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        color: AppTheme.background,
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.border),
      ),
      child: const Icon(
        Icons.person_outline,
        size: 65,
        color: AppTheme.teal,
      ),
    );
  }

  InputDecoration _decoracaoCampo({
    required String label,
    String? hint,
    required IconData icone,
    bool alinharLabelComHint = false,
    String? prefixText,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: alinharLabelComHint,
      prefixIcon: Icon(
        icone,
        color: AppTheme.teal,
      ),
      prefixText: prefixText,
      filled: true,
      fillColor: AppTheme.background,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar meu perfil'),
      ),
      body: _construirConteudo(),
      bottomNavigationBar: _carregando
      ? null
      : SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: const BoxDecoration(
              color: AppTheme.surface,
              border: Border(
                top: BorderSide(color: AppTheme.border),
              ),
            ),
            child: SizedBox(
              height: 54,
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppTheme.border,
                  disabledForegroundColor: AppTheme.textSecondary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _salvando || _erro != null
                    ? null
                    : _salvar,
                icon: _salvando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _salvando
                      ? 'Salvando alterações...'
                      : 'Salvar alterações',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ),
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
              'Carregando especialidades...',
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
                  'Não foi possível carregar as especialidades',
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
              ],
            ),
          ),
        ),
      );
    }

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _construirSecaoFoto(),
          const SizedBox(height: 24),
          Text(
            'Informações profissionais',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _descricaoController,
            maxLines: 4,
            maxLength: 5000,
            decoration: _decoracaoCampo(
              label: 'Descrição profissional',
              hint: 'Conte um pouco sobre seus serviços...',
              icone: Icons.description_outlined,
              alinharLabelComHint: true,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _whatsappController,
            keyboardType: TextInputType.phone,
            decoration: _decoracaoCampo(
              label: 'WhatsApp',
              hint: '(84) 99999-9999',
              icone: Icons.phone_outlined,
              prefixText: '+55 ',
            ),
            validator: (valor) {
              final numeros = (valor ?? '').replaceAll(
                RegExp(r'\D'),
                '',
              );

              if (numeros.isEmpty) {
                return null;
              }

              if (numeros.length != 10 && numeros.length != 11) {
                return 'Informe DDD e número (10 ou 11 dígitos).';
              }

              return null;
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            key: ValueKey(_estadoSelecionadoId),
            initialValue: _estadoSelecionadoId,
            isExpanded: true,
            decoration: _decoracaoCampo(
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
            onChanged: _salvando || _estados.isEmpty
                ? null
                : (valor) {
                    _selecionarEstado(valor);
                  },
          ),
          const SizedBox(height: 16),
         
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
            decoration: _decoracaoCampo(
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
            onChanged: _salvando ||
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
          const SizedBox(height: 24),
          const Text(
            'Minhas especialidades',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Selecione os serviços que você oferece.',
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),

          const SizedBox(height: 14),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.border),
            ),
            child: _categorias.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Nenhuma especialidade disponível.',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  )
                : Column(
                    children: _categorias.map((categoria) {
                      final selecionada =
                          _categoriasSelecionadas.contains(categoria.id);

                      return CheckboxListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppTheme.primary,
                        value: selecionada,
                        title: Text(
                          categoria.nome,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: selecionada
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        subtitle: selecionada
                            ? const Text(
                                'Especialidade selecionada',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.teal,
                                ),
                              )
                            : null,
                        onChanged: _salvando
                            ? null
                            : (valor) {
                                _alternarCategoria(
                                  categoria.id,
                                  valor ?? false,
                                );
                              },
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}
