import 'package:flutter/material.dart';

import '../data/profissional_perfil_service.dart';
import '../domain/perfil_profissional.dart';
import '../domain/categoria_servico.dart';

import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import '../../../core/config/api_config.dart';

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

  late final TextEditingController _descricaoController;
  late final TextEditingController _whatsappController;
  late final TextEditingController _municipioController;
  late final TextEditingController _ufController;

  List<CategoriaServico> _categorias = [];
  final Set<String> _categoriasSelecionadas = {};

  final ImagePicker _imagePicker = ImagePicker();

  Uint8List? _imagemSelecionada;
  String? _nomeImagemSelecionada;
  String? _fotoUrlAtual;

  bool _enviandoFoto = false;
  bool _carregando = true;
  bool _salvando = false;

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

    super.dispose();
  }

  Future<void> _carregarCategorias() async {
    try {
      final categorias = await _service.listarCategorias();

      if (!mounted) return;

      setState(() {
        _categorias = categorias.where((c) => c.ativa).toList();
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Foto de perfil',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            _construirFotoPerfil(),
            const SizedBox(height: 12),
            Text(
              _imagemSelecionada != null
                  ? 'Prévia da nova fotografia'
                  : 'Sua fotografia profissional',
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: _enviandoFoto || _salvando
                      ? null
                      : () => _selecionarFoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galeria'),
                ),
                OutlinedButton.icon(
                  onPressed: _enviandoFoto || _salvando
                      ? null
                      : () => _selecionarFoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Câmera'),
                ),
              ],
            ),
            if (_imagemSelecionada != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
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
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'JPG, PNG ou WEBP. Tamanho máximo: 5 MB.',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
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
    return CircleAvatar(
      radius: 60,
      backgroundColor: Colors.blueGrey.shade100,
      child: Icon(
        Icons.person,
        size: 65,
        color: Colors.blueGrey.shade700,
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
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _salvando || _erro != null ? null : _salvar,
                    icon: _salvando
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      _salvando ? 'Salvando...' : 'Salvar alterações',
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
        child: CircularProgressIndicator(),
      );
    }

    if (_erro != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _erro!,
            textAlign: TextAlign.center,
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
            decoration: const InputDecoration(
              labelText: 'Descrição profissional',
              hintText: 'Conte um pouco sobre seus serviços...',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _whatsappController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'WhatsApp',
              hintText: '(84) 99999-9999',
              prefixIcon: Icon(Icons.phone_outlined),
              prefixText: '+55 ',
              border: OutlineInputBorder(),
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
          TextFormField(
            controller: _municipioController,
            maxLength: 120,
            decoration: const InputDecoration(
              labelText: 'Município',
              prefixIcon: Icon(Icons.location_city),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _ufController,
            textCapitalization: TextCapitalization.characters,
            maxLength: 2,
            decoration: const InputDecoration(
              labelText: 'UF',
              hintText: 'RN',
              prefixIcon: Icon(Icons.map_outlined),
              border: OutlineInputBorder(),
            ),
            validator: (valor) {
              final texto = valor?.trim() ?? '';

              if (texto.isEmpty) return null;

              if (!RegExp(r'^[a-zA-Z]{2}$').hasMatch(texto)) {
                return 'Informe uma UF com duas letras.';
              }

              return null;
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Minhas especialidades',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Selecione os serviços que você oferece.',
          ),
          const SizedBox(height: 12),
          ..._categorias.map((categoria) {
            return CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(categoria.nome),
              value: _categoriasSelecionadas.contains(categoria.id),
              onChanged: _salvando
                  ? null
                  : (valor) {
                      _alternarCategoria(
                        categoria.id,
                        valor ?? false,
                      );
                    },
            );
          }),
        ],
      ),
    );
  }
}
