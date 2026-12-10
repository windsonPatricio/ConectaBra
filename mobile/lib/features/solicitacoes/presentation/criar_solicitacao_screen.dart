import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_client.dart';
import '../../profissionais/domain/profissional_publico_detalhe.dart';
import '../data/solicitacoes_service.dart';
import '../domain/solicitacao_servico.dart';
import '../../../core/theme/app_theme.dart';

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
      height: 116,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _imagensSelecionadas.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final imagem = _imagensSelecionadas[index];

          return Container(
            width: 108,
            height: 108,
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: AppTheme.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FutureBuilder<Uint8List>(
                    future: imagem.readAsBytes(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        );
                      }

                      return Image.memory(
                        snapshot.data!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) {
                          return const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: AppTheme.textSecondary,
                              size: 30,
                            ),
                          );
                        },
                      );
                    },
                  ),

                  Positioned(
                    top: 5,
                    right: 5,
                    child: Material(
                      color: Colors.black54,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _enviando
                            ? null
                            : () => _removerImagem(index),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 17,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  InputDecoration _decoracaoCampo({
    required String label,
    String? hint,
    required IconData icone,
    bool alinharLabelComHint = false,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: alinharLabelComHint,
      prefixIcon: Icon(
        icone,
        color: AppTheme.teal,
      ),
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
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: AppTheme.background,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.engineering_outlined,
                          color: AppTheme.primary,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 11),
                      const Expanded(
                        child: Text(
                          'Profissional selecionado',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.check_circle,
                        color: AppTheme.success,
                        size: 21,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 25,
                          backgroundColor: AppTheme.primary,
                          child: Icon(
                            Icons.person_outline,
                            color: Colors.white,
                            size: 27,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Text(
                            profissional.nome,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
              decoration: _decoracaoCampo(
                label: 'Categoria do serviço',
                icone: Icons.handyman_outlined,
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
              decoration: _decoracaoCampo(
                label: 'Descreva o serviço',
                hint: 'Explique o que precisa ser feito, medidas, materiais e outros detalhes...',
                icone: Icons.description_outlined,
                alinharLabelComHint: true,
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
              decoration: _decoracaoCampo(
                label: 'Local do serviço',
                hint: 'Rua, bairro, município e referência',
                icone: Icons.location_on_outlined,
              ),
              validator: (valor) {
                if (valor == null || valor.trim().isEmpty) {
                  return 'Informe o local do serviço.';
                }

                return null;
              },
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: AppTheme.background,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.photo_library_outlined,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(width: 11),
                      const Expanded(
                        child: Text(
                          'Fotos do serviço',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        '${_imagensSelecionadas.length} selecionada(s)',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Adicione fotos para ajudar o profissional a entender melhor o trabalho. Até 5 MB por imagem.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _construirGaleriaSelecionada(),
                  if (_imagensSelecionadas.isNotEmpty)
                    const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 50),
                        foregroundColor: AppTheme.primary,
                        side: const BorderSide(color: AppTheme.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      onPressed: _enviando || _selecionandoImagens
                          ? null
                          : _selecionarImagens,
                      icon: _selecionandoImagens
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add_photo_alternate_outlined),
                      label: Text(
                        _selecionandoImagens
                            ? 'Selecionando imagens...'
                            : 'Adicionar fotos',
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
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
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.background,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: AppTheme.border),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: AppTheme.teal,
                    size: 22,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Após enviar, o profissional receberá sua solicitação e poderá aceitar ou recusar. Você poderá acompanhar todo o andamento pelo ConectaObra.',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 56,
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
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
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
