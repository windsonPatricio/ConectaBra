import 'package:flutter/material.dart';

import '../../avaliacoes/data/avaliacoes_service.dart';
import '../../avaliacoes/domain/status_avaliacao.dart';

import '../../../core/network/api_client.dart';
import '../data/solicitacoes_service.dart';
import '../domain/solicitacao_servico.dart';
import '../domain/historico_solicitacao.dart';
import 'dart:typed_data';
import '../domain/anexo_solicitacao.dart';
import 'package:image_picker/image_picker.dart';

class DetalheSolicitacaoScreen extends StatefulWidget {
  const DetalheSolicitacaoScreen({
    super.key,
    required this.solicitacaoId,
  });

  final String solicitacaoId;

  @override
  State<DetalheSolicitacaoScreen> createState() =>
      _DetalheSolicitacaoScreenState();
}

class _DetalheSolicitacaoScreenState extends State<DetalheSolicitacaoScreen> {
  final SolicitacoesService _service = SolicitacoesService();
  final AvaliacoesService _avaliacoesService = AvaliacoesService();
  List<AnexoSolicitacao> _anexos = [];
  final Map<String, Future<Uint8List>> _downloads = {};
  String? _tipoUsuario;
  StatusAvaliacao? _statusAvaliacao;
  bool _enviandoAnexo = false;
  bool _enviandoAvaliacao = false;

  SolicitacaoServico? _solicitacao;
  List<HistoricoSolicitacao> _historico = [];

  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final tipoUsuario = await _service.obterTipoUsuario();

      final solicitacao = await _service.obterDetalhe(
        widget.solicitacaoId,
      );

      final historico = await _service.listarHistorico(
        widget.solicitacaoId,
      );

      final anexos = await _service.listarAnexos(
        widget.solicitacaoId,
      );

      StatusAvaliacao? statusAvaliacao;

      if (tipoUsuario == 'CLIENTE' && solicitacao.status == 'CONCLUIDA') {
        statusAvaliacao = await _avaliacoesService.obterStatusSolicitacao(
          solicitacaoId: widget.solicitacaoId,
        );
      }

      if (!mounted) return;

      setState(() {
        _solicitacao = solicitacao;
        _historico = historico;
        _anexos = anexos;
        _downloads.clear();
        _tipoUsuario = tipoUsuario;
        _statusAvaliacao = statusAvaliacao;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        if (e is ApiException && e.body is Map) {
          _erro = e.body['message']?.toString();
        } else {
          _erro = 'Não foi possível carregar os detalhes.';
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  String _nomeStatus(String status) {
    const nomes = {
      'PENDENTE': 'Pendente',
      'ACEITA': 'Aceita',
      'RECUSADA': 'Recusada',
      'EM_NEGOCIACAO': 'Em negociação',
      'EM_EXECUCAO': 'Em execução',
      'AGUARDANDO_CONFIRMACAO': 'Aguardando confirmação',
      'CONCLUIDA': 'Concluída',
      'CANCELADA': 'Cancelada',
    };

    return nomes[status] ?? status;
  }

  Color _corStatus(String status) {
    switch (status) {
      case 'PENDENTE':
        return Colors.orange;
      case 'ACEITA':
        return Colors.blue;
      case 'RECUSADA':
        return Colors.red;
      case 'EM_NEGOCIACAO':
        return Colors.deepPurple;
      case 'EM_EXECUCAO':
        return Colors.indigo;
      case 'AGUARDANDO_CONFIRMACAO':
        return Colors.deepOrange;
      case 'CONCLUIDA':
        return Colors.green;
      case 'CANCELADA':
        return Colors.grey;
      default:
        return Colors.blueGrey;
    }
  }

  Future<Uint8List> _imagemDoAnexo(
    AnexoSolicitacao anexo,
  ) {
    return _downloads.putIfAbsent(
      anexo.id,
      () => _service.baixarAnexo(
        solicitacaoId: widget.solicitacaoId,
        anexoId: anexo.id,
      ),
    );
  }

  Future<void> _selecionarEEnviarAnexo() async {
    if (_enviandoAnexo || _solicitacao == null) {
      return;
    }

    try {
      final XFile? imagem = await ImagePicker().pickImage(
        source: ImageSource.gallery,
      );

      if (imagem == null || !mounted) {
        return;
      }

      final extensao = imagem.name.split('.').last.toLowerCase();

      if (!['jpg', 'jpeg', 'png', 'webp'].contains(extensao)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Utilize uma imagem JPEG, PNG ou WEBP.'),
          ),
        );
        return;
      }

      final bytes = await imagem.readAsBytes();

      if (bytes.isEmpty) {
        throw const FormatException('A imagem está vazia.');
      }

      if (bytes.length > 5 * 1024 * 1024) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('A imagem deve ter no máximo 5 MB.'),
          ),
        );
        return;
      }

      setState(() {
        _enviandoAnexo = true;
      });

      await _service.enviarAnexo(
        solicitacaoId: widget.solicitacaoId,
        bytes: bytes,
        nomeArquivo: imagem.name,
      );

      final anexosAtualizados = await _service.listarAnexos(
        widget.solicitacaoId,
      );

      if (!mounted) return;

      setState(() {
        _anexos = anexosAtualizados;
        _downloads.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto enviada com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      String mensagem = 'Não foi possível enviar a imagem.';

      if (e is ApiException && e.body is Map) {
        mensagem = e.body['message']?.toString() ?? mensagem;
      } else if (e is FormatException) {
        mensagem = e.message;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensagem)),
      );
    } finally {
      if (mounted) {
        setState(() {
          _enviandoAnexo = false;
        });
      }
    }
  }

  String _formatarData(DateTime data) {
    final local = data.toLocal();

    final dia = local.day.toString().padLeft(2, '0');
    final mes = local.month.toString().padLeft(2, '0');
    final ano = local.year;

    final hora = local.hour.toString().padLeft(2, '0');
    final minuto = local.minute.toString().padLeft(2, '0');

    return '$dia/$mes/$ano às $hora:$minuto';
  }

  Widget _construirAnexos() {
    if (_anexos.isEmpty && _tipoUsuario != 'CLIENTE') {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.photo_library_outlined),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Fotos e anexos',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text('${_anexos.length}'),
              ],
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final colunas = constraints.maxWidth >= 500 ? 3 : 2;

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _anexos.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: colunas,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1,
                  ),
                  itemBuilder: (context, index) {
                    final anexo = _anexos[index];

                    return ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: FutureBuilder<Uint8List>(
                        future: _imagemDoAnexo(anexo),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const ColoredBox(
                              color: Color(0xFFECEFF1),
                              child: Center(
                                child: CircularProgressIndicator(),
                              ),
                            );
                          }

                          if (snapshot.hasError || !snapshot.hasData) {
                            return const ColoredBox(
                              color: Color(0xFFECEFF1),
                              child: Center(
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  size: 40,
                                  color: Colors.grey,
                                ),
                              ),
                            );
                          }

                          final bytes = snapshot.data!;

                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                _abrirImagem(bytes, anexo);
                              },
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.memory(
                                    bytes,
                                    fit: BoxFit.cover,
                                  ),
                                  const Positioned(
                                    right: 6,
                                    top: 6,
                                    child: CircleAvatar(
                                      radius: 15,
                                      backgroundColor: Colors.black54,
                                      child: Icon(
                                        Icons.zoom_in,
                                        size: 18,
                                        color: Colors.white,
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
                  },
                );
              },
            ),
            if (_tipoUsuario == 'CLIENTE') ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _enviandoAnexo ? null : _selecionarEEnviarAnexo,
                  icon: _enviandoAnexo
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(
                    _enviandoAnexo ? 'Enviando imagem...' : 'Adicionar foto',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _abrirImagem(
    Uint8List bytes,
    AnexoSolicitacao anexo,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          child: SizedBox(
            width: MediaQuery.of(context).size.width * 0.85,
            height: MediaQuery.of(context).size.height * 0.7,
            child: Stack(
              children: [
                Positioned.fill(
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 4,
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: IconButton.filled(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                    },
                    icon: const Icon(Icons.close),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _construirInformacao(
    IconData icone,
    String titulo,
    String valor,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirHistorico() {
    if (_historico.isEmpty) {
      return const Text('Nenhuma movimentação registrada.');
    }

    return Column(
      children: _historico.map((item) {
        final cor = _corStatus(item.statusNovo);

        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: cor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_outline,
                  color: cor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _nomeStatus(item.statusNovo),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: cor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Responsável: ${item.atorNome}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    if (item.motivo != null && item.motivo!.isNotEmpty)
                      Text(
                        item.motivo!,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          height: 1.4,
                        ),
                      ),
                    const SizedBox(height: 5),
                    Text(
                      _formatarData(item.criadoEm),
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Future<String?> _pedirMotivo({
    required String titulo,
  }) async {
    final controller = TextEditingController();

    final resultado = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(titulo),
          content: TextField(
            controller: controller,
            maxLength: 1000,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Descreva o motivo (opcional quando aplicável)',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Voltar'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, controller.text.trim());
              },
              child: const Text('Continuar'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    return resultado?.trim();
  }

  String _mensagemErro(Object erro) {
    if (erro is ApiException && erro.body is Map) {
      return erro.body['message']?.toString() ??
          'Não foi possível realizar a operação.';
    }

    if (erro is FormatException) {
      return erro.message;
    }

    return 'Não foi possível realizar a operação.';
  }

  Future<void> _executarAcao({
    required Future<void> Function() acao,
    required String sucesso,
  }) async {
    setState(() {
      _carregando = true;
    });

    try {
      await acao();

      if (!mounted) return;

      await _carregar();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(sucesso),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _carregando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_mensagemErro(e)),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _alterarStatus(
    String status, {
    String? motivo,
  }) async {
    await _executarAcao(
      acao: () async {
        await _service.atualizarStatus(
          solicitacaoId: widget.solicitacaoId,
          status: status,
          motivo: motivo,
        );
      },
      sucesso: 'Solicitação atualizada com sucesso!',
    );
  }

  Future<void> _recusarSolicitacao() async {
    final motivo = await _pedirMotivo(
      titulo: 'Motivo da recusa',
    );

    if (!mounted || motivo == null) return;

    await _alterarStatus(
      'RECUSADA',
      motivo: motivo.isEmpty ? null : motivo,
    );
  }

  Future<void> _cancelarSolicitacao() async {
    final motivo = await _pedirMotivo(
      titulo: 'Motivo do cancelamento',
    );

    if (!mounted || motivo == null) return;

    if (motivo.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('O motivo do cancelamento é obrigatório.'),
        ),
      );
      return;
    }

    await _executarAcao(
      acao: () async {
        await _service.cancelar(
          solicitacaoId: widget.solicitacaoId,
          motivo: motivo,
        );
      },
      sucesso: 'Solicitação cancelada.',
    );
  }

  Future<void> _confirmarConclusao() async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirmar conclusão'),
          content: const Text(
            'Você confirma que o serviço foi concluído?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Voltar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirmar'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmou != true) return;

    await _executarAcao(
      acao: () async {
        await _service.confirmarConclusao(
          widget.solicitacaoId,
        );
      },
      sucesso: 'Conclusão confirmada com sucesso!',
    );
  }

  Future<void> _avaliarProfissional() async {
    if (_enviandoAvaliacao || _statusAvaliacao?.avaliada == true) {
      return;
    }

    final comentarioController = TextEditingController();
    int notaSelecionada = 0;

    final dados = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Avaliar profissional'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Como foi sua experiência com o serviço?',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        return IconButton(
                          onPressed: () {
                            setDialogState(() {
                              notaSelecionada = index + 1;
                            });
                          },
                          iconSize: 34,
                          icon: Icon(
                            index < notaSelecionada
                                ? Icons.star
                                : Icons.star_border,
                            color: Colors.amber,
                          ),
                        );
                      }),
                    ),
                    Text(
                      notaSelecionada == 0
                          ? 'Selecione uma nota'
                          : '$notaSelecionada de 5 estrelas',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: comentarioController,
                      maxLength: 2000,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Comentário (opcional)',
                        hintText: 'Conte como foi sua experiência...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: notaSelecionada == 0
                      ? null
                      : () {
                          Navigator.pop(
                            dialogContext,
                            {
                              'nota': notaSelecionada,
                              'comentario': comentarioController.text.trim(),
                            },
                          );
                        },
                  child: const Text('Enviar avaliação'),
                ),
              ],
            );
          },
        );
      },
    );

    comentarioController.dispose();

    if (!mounted || dados == null) return;

    setState(() {
      _enviandoAvaliacao = true;
    });

    try {
      final nota = dados['nota'] as int;
      final comentario = dados['comentario'] as String;

      final avaliacao = await _avaliacoesService.criar(
        solicitacaoId: widget.solicitacaoId,
        nota: nota,
        comentario: comentario.isEmpty ? null : comentario,
      );

      if (!mounted) return;

      setState(() {
        _statusAvaliacao = StatusAvaliacao(
          avaliada: true,
          avaliacao: avaliacao,
        );
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Avaliação enviada com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_mensagemErro(e)),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _enviandoAvaliacao = false;
        });
      }
    }
  }

  Widget _construirAvaliacao() {
    if (_tipoUsuario != 'CLIENTE' ||
        _solicitacao?.status != 'CONCLUIDA' ||
        _statusAvaliacao == null) {
      return const SizedBox.shrink();
    }

    final status = _statusAvaliacao!;
    final avaliacao = status.avaliacao;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.star_outline, color: Colors.amber),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    status.avaliada ? 'Sua avaliação' : 'Avalie o profissional',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (status.avaliada && avaliacao != null) ...[
              Row(
                children: [
                  ...List.generate(5, (index) {
                    return Icon(
                      index < avaliacao.nota ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 28,
                    );
                  }),
                  const SizedBox(width: 8),
                  Text(
                    '${avaliacao.nota}/5',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              if (avaliacao.comentario?.isNotEmpty == true) ...[
                const SizedBox(height: 12),
                Text(
                  avaliacao.comentario!,
                  style: const TextStyle(height: 1.5),
                ),
              ],
              const SizedBox(height: 8),
              const Text(
                'Obrigado por avaliar este profissional!',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ] else ...[
              const Text(
                'Sua opinião ajuda outros clientes a escolherem '
                'um bom profissional.',
                style: TextStyle(height: 1.5),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _enviandoAvaliacao ? null : _avaliarProfissional,
                  icon: _enviandoAvaliacao
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.star),
                  label: Text(
                    _enviandoAvaliacao
                        ? 'Enviando avaliação...'
                        : 'Avaliar profissional',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _construirAcoes() {
    final solicitacao = _solicitacao!;

    final status = solicitacao.status;
    final tipo = _tipoUsuario;

    final botoes = <Widget>[];

    // AÇÕES DO PROFISSIONAL
    if (tipo == 'PROFISSIONAL') {
      switch (status) {
        case 'PENDENTE':
          botoes.add(
            FilledButton.icon(
              onPressed: () => _alterarStatus('ACEITA'),
              icon: const Icon(Icons.check),
              label: const Text('Aceitar'),
            ),
          );

          botoes.add(
            OutlinedButton.icon(
              onPressed: _recusarSolicitacao,
              icon: const Icon(Icons.close),
              label: const Text('Recusar'),
            ),
          );
          break;

        case 'ACEITA':
          botoes.add(
            FilledButton.icon(
              onPressed: () => _alterarStatus('EM_NEGOCIACAO'),
              icon: const Icon(Icons.handshake_outlined),
              label: const Text('Iniciar negociação'),
            ),
          );

          botoes.add(
            FilledButton.icon(
              onPressed: () => _alterarStatus('EM_EXECUCAO'),
              icon: const Icon(Icons.construction),
              label: const Text('Iniciar execução'),
            ),
          );

          botoes.add(
            OutlinedButton.icon(
              onPressed: _cancelarSolicitacao,
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Cancelar'),
            ),
          );
          break;

        case 'EM_NEGOCIACAO':
          botoes.add(
            FilledButton.icon(
              onPressed: () => _alterarStatus('EM_EXECUCAO'),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Iniciar execução'),
            ),
          );

          botoes.add(
            OutlinedButton.icon(
              onPressed: _cancelarSolicitacao,
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Cancelar'),
            ),
          );
          break;

        case 'EM_EXECUCAO':
          botoes.add(
            FilledButton.icon(
              onPressed: () => _alterarStatus(
                'AGUARDANDO_CONFIRMACAO',
              ),
              icon: const Icon(Icons.task_alt),
              label: const Text('Marcar serviço como concluído'),
            ),
          );
          break;
      }
    }

    // AÇÕES DO CLIENTE
    if (tipo == 'CLIENTE') {
      if (status == 'AGUARDANDO_CONFIRMACAO') {
        botoes.add(
          FilledButton.icon(
            onPressed: _confirmarConclusao,
            icon: const Icon(Icons.verified_outlined),
            label: const Text('Confirmar conclusão'),
          ),
        );
      }

      if ([
        'PENDENTE',
        'ACEITA',
        'EM_NEGOCIACAO',
      ].contains(status)) {
        botoes.add(
          OutlinedButton.icon(
            onPressed: _cancelarSolicitacao,
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('Cancelar solicitação'),
          ),
        );
      }
    }

    if (botoes.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.touch_app_outlined),
                SizedBox(width: 10),
                Text(
                  'Ações disponíveis',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: botoes,
            ),
          ],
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.red,
              ),
              const SizedBox(height: 12),
              Text(
                _erro!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _carregar,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    final solicitacao = _solicitacao!;

    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    solicitacao.categoriaNome,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Chip(
                    label: Text(
                      _nomeStatus(solicitacao.status),
                      style: const TextStyle(color: Colors.white),
                    ),
                    backgroundColor: _corStatus(solicitacao.status),
                    side: BorderSide.none,
                  ),
                  const Divider(height: 28),
                  _construirInformacao(
                    Icons.person_outline,
                    'Cliente',
                    solicitacao.clienteNome,
                  ),
                  _construirInformacao(
                    Icons.engineering_outlined,
                    'Profissional',
                    solicitacao.profissionalNome,
                  ),
                  _construirInformacao(
                    Icons.location_on_outlined,
                    'Local do serviço',
                    solicitacao.localServico,
                  ),
                  _construirInformacao(
                    Icons.calendar_today_outlined,
                    'Data da solicitação',
                    _formatarData(solicitacao.criadaEm),
                  ),
                  const Text(
                    'Descrição do serviço',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    solicitacao.descricao,
                    style: const TextStyle(height: 1.5),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _construirAcoes(),
          const SizedBox(height: 16),
          _construirAvaliacao(),
          const SizedBox(height: 20),
          _construirAnexos(),
          const SizedBox(height: 20),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.history),
                      SizedBox(width: 10),
                      Text(
                        'Histórico da solicitação',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _construirHistorico(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _service.close();
    _avaliacoesService.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhes da solicitação'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: _carregando ? null : _carregar,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _construirConteudo(),
    );
  }
}
