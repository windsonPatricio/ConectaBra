import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_client.dart';
import '../../profissionais/domain/profissional_publico_detalhe.dart';
import '../data/solicitacoes_service.dart';
import '../domain/solicitacao_servico.dart';

class CriarSolicitacaoScreen extends StatefulWidget {
  const CriarSolicitacaoScreen({
    super.key,
    required this.profissional,
  });

  final ProfissionalPublicoDetalhe profissional;

  @override
  State<CriarSolicitacaoScreen> createState() => _CriarSolicitacaoScreenState();
}

class _CriarSolicitacaoScreenState extends State<CriarSolicitacaoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = SolicitacoesService();
  final _imagePicker = ImagePicker();

  final _descricaoController = TextEditingController();
  final _localController = TextEditingController();

  final List<XFile> _imagensSelecionadas = [];

  String? _categoriaId;
  bool _enviando = false;
  bool _selecionandoImagens = false;

  static const int _tamanhoMaximo = 5 * 1024 * 1024;

  @override
  void initState() {
    super.initState();

    if (widget.profissional.categorias.isNotEmpty) {
      _categoriaId = widget.profissional.categorias.first.id;
    }
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    _localController.dispose();
    _service.close();
    super.dispose();
  }

  Future<void> _selecionarImagens() async {
    if (_enviando || _selecionandoImagens) return;

    setState(() {
      _selecionandoImagens = true;
    });

    try {
      final selecionadas = await _imagePicker.pickMultiImage();

      if (!mounted || selecionadas.isEmpty) return;

      final validas = <XFile>[];
      int rejeitadas = 0;

      for (final imagem in selecionadas) {
        final extensao = imagem.name.split('.').last.toLowerCase();

        if (!['jpg', 'jpeg', 'png', 'webp'].contains(extensao)) {
          rejeitadas++;
          continue;
        }

        final tamanho = await imagem.length();

        if (tamanho == 0 || tamanho > _tamanhoMaximo) {
          rejeitadas++;
          continue;
        }

        validas.add(imagem);
      }

      if (!mounted) return;

      setState(() {
        _imagensSelecionadas.addAll(validas);
      });

      if (rejeitadas > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$rejeitadas imagem(ns) ignorada(s). '
              'Utilize JPEG, PNG ou WEBP de até 5 MB.',
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível selecionar as imagens.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _selecionandoImagens = false;
        });
      }
    }
  }

  void _removerImagem(int indice) {
    setState(() {
      _imagensSelecionadas.removeAt(indice);
    });
  }

  Future<void> _enviarSolicitacao() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _enviando = true;
    });

    try {
      // Primeiro cria a solicitação no backend.
      final solicitacao = await _service.criar(
        profissionalId: widget.profissional.id,
        categoriaId: _categoriaId!,
        descricao: _descricaoController.text,
        localServico: _localController.text,
      );

      // Depois envia os anexos individualmente.
      int enviados = 0;
      bool falhaAnexo = false;

      for (final imagem in _imagensSelecionadas) {
        try {
          final bytes = await imagem.readAsBytes();

          await _service.enviarAnexo(
            solicitacaoId: solicitacao.id,
            bytes: bytes,
            nomeArquivo: imagem.name,
          );

          enviados++;
        } catch (_) {
          falhaAnexo = true;
          break;
        }
      }

      if (!mounted) return;

      String mensagem = 'Solicitação enviada com sucesso!';

      if (_imagensSelecionadas.isNotEmpty) {
        if (falhaAnexo) {
          mensagem = 'Solicitação criada. $enviados de '
              '${_imagensSelecionadas.length} foto(s) enviada(s). '
              'Você poderá tentar anexar as demais nos detalhes.';
        } else {
          mensagem = 'Solicitação criada com $enviados foto(s) anexada(s)!';
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mensagem),
          backgroundColor: falhaAnexo ? Colors.orange : Colors.green,
        ),
      );

      Navigator.of(context).pop<SolicitacaoServico>(solicitacao);
    } catch (e) {
      if (!mounted) return;

      String mensagem = 'Não foi possível enviar a solicitação.';

      if (e is ApiException && e.body is Map) {
        mensagem = e.body['message']?.toString() ?? mensagem;
      } else if (e is FormatException) {
        mensagem = e.message;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mensagem),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _enviando = false;
        });
      }
    }
  }

  Widget _construirGaleriaSelecionada() {
    if (_imagensSelecionadas.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _imagensSelecionadas.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final imagem = _imagensSelecionadas[index];

          return SizedBox(
            width: 100,
            height: 100,
            child: Stack(
              children: [
                Positioned.fill(
                  child: FutureBuilder<Uint8List>(
                    future: imagem.readAsBytes(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }

                      return ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          snapshot.data!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) {
                            return const Icon(Icons.broken_image);
                          },
                        ),
                      );
                    },
                  ),
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black54,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _enviando ? null : () => _removerImagem(index),
                    icon: const Icon(Icons.close, size: 18),
                    tooltip: 'Remover imagem',
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profissional = widget.profissional;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Solicitar serviço'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Profissional selecionado',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const CircleAvatar(
                          child: Icon(Icons.engineering),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            profissional.nome,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Sobre o serviço',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _categoriaId,
              decoration: const InputDecoration(
                labelText: 'Categoria do serviço',
                prefixIcon: Icon(Icons.handyman_outlined),
                border: OutlineInputBorder(),
              ),
              items: profissional.categorias.map((categoria) {
                return DropdownMenuItem<String>(
                  value: categoria.id,
                  child: Text(categoria.nome),
                );
              }).toList(),
              onChanged: _enviando
                  ? null
                  : (valor) {
                      setState(() {
                        _categoriaId = valor;
                      });
                    },
              validator: (valor) {
                if (valor == null || valor.isEmpty) {
                  return 'Selecione uma categoria.';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _descricaoController,
              enabled: !_enviando,
              maxLines: 5,
              maxLength: 5000,
              decoration: const InputDecoration(
                labelText: 'Descreva o serviço',
                hintText: 'Explique o que precisa ser feito, '
                    'medidas, materiais e outros detalhes...',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.description_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (valor) {
                if (valor == null || valor.trim().isEmpty) {
                  return 'Descreva o serviço desejado.';
                }

                if (valor.trim().length > 5000) {
                  return 'A descrição deve ter até 5000 caracteres.';
                }

                return null;
              },
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _localController,
              enabled: !_enviando,
              maxLines: 2,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'Local do serviço',
                hintText: 'Rua, bairro, município e referência',
                prefixIcon: Icon(Icons.location_on_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (valor) {
                if (valor == null || valor.trim().isEmpty) {
                  return 'Informe o local do serviço.';
                }

                return null;
              },
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Icon(Icons.photo_library_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Fotos do serviço',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(
                  '${_imagensSelecionadas.length} selecionada(s)',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Adicione fotos para ajudar o profissional '
              'a entender melhor o trabalho. Até 5 MB por imagem.',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            _construirGaleriaSelecionada(),
            if (_imagensSelecionadas.isNotEmpty) const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed:
                  _enviando || _selecionandoImagens ? null : _selecionarImagens,
              icon: _selecionandoImagens
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.add_photo_alternate_outlined),
              label: Text(
                _selecionandoImagens
                    ? 'Selecionando imagens...'
                    : 'Adicionar fotos',
              ),
            ),
            const SizedBox(height: 20),
            Card(
              color: Colors.blueGrey.shade50,
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.blueGrey,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Após enviar, o profissional receberá '
                        'sua solicitação e poderá aceitar ou recusar. '
                        'Você poderá acompanhar todo o andamento '
                        'pelo ConectaObra.',
                        style: TextStyle(height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _enviando || _selecionandoImagens
                    ? null
                    : _enviarSolicitacao,
                icon: _enviando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_outlined),
                label: Text(
                  _enviando
                      ? 'Enviando solicitação e fotos...'
                      : 'Enviar solicitação',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
