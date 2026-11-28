import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/api_config.dart';
import '../data/busca_profissionais_service.dart';
import '../domain/profissional_publico_detalhe.dart';

import '../../avaliacoes/data/avaliacoes_service.dart';
import '../../avaliacoes/domain/resumo_avaliacoes.dart';

import '../../solicitacoes/data/solicitacoes_service.dart';
import '../../solicitacoes/domain/solicitacao_servico.dart';
import '../../solicitacoes/presentation/criar_solicitacao_screen.dart';
import '../../solicitacoes/presentation/detalhe_solicitacao_screen.dart';

class DetalheProfissionalScreen extends StatefulWidget {
  const DetalheProfissionalScreen({
    super.key,
    required this.profissionalId,
  });

  final String profissionalId;

  @override
  State<DetalheProfissionalScreen> createState() =>
      _DetalheProfissionalScreenState();
}

class _DetalheProfissionalScreenState extends State<DetalheProfissionalScreen> {
  final _service = BuscaProfissionaisService();
  final _solicitacoesService = SolicitacoesService();
  final _avaliacoesService = AvaliacoesService();

  String? _erro;
  ResumoAvaliacoes? _resumoAvaliacoes;
  ProfissionalPublicoDetalhe? _profissional;

  bool _carregando = true;
  bool _abrindoWhatsApp = false;
  bool _ehCliente = false;
  bool _falhaCarregarAvaliacoes = false;
  bool _carregandoMaisAvaliacoes = false;

  @override
  void initState() {
    super.initState();
    _carregarDetalhes();
  }

  @override
  void dispose() {
    _service.close();
    _solicitacoesService.close();
    _avaliacoesService.close();
    super.dispose();
  }

  Future<void> _carregarDetalhes() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final profissional = await _service.obterDetalhe(
        widget.profissionalId,
      );

      // Consulta as avaliações públicas do profissional.
      ResumoAvaliacoes? resumo;
      bool falhaAvaliacoes = false;

      try {
        resumo = await _avaliacoesService.listarPorProfissional(
          profissionalId: profissional.id,
          pagina: 0,
          tamanho: 5,
        );
      } catch (_) {
        falhaAvaliacoes = true;
      }

      // Identifica o tipo da conta autenticada.
      String? tipoUsuario;

      try {
        tipoUsuario = await _solicitacoesService.obterTipoUsuario();
      } catch (_) {
        tipoUsuario = null;
      }

      if (!mounted) return;

      setState(() {
        _profissional = profissional;
        _ehCliente = tipoUsuario == 'CLIENTE';
        _resumoAvaliacoes = resumo;
        _falhaCarregarAvaliacoes = falhaAvaliacoes;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _erro = 'Não foi possível carregar os dados do profissional.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  Future<void> _abrirWhatsApp() async {
    final telefone = _profissional?.whatsappE164;

    if (telefone == null || telefone.trim().isEmpty) {
      return;
    }

    final numeros = telefone.replaceAll(
      RegExp(r'\D'),
      '',
    );

    if (!RegExp(r'^[1-9]\d{7,14}$').hasMatch(numeros)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('O número de WhatsApp não é válido.'),
        ),
      );
      return;
    }

    setState(() {
      _abrindoWhatsApp = true;
    });

    try {
      final mensagem = Uri.encodeComponent(
        'Olá! Encontrei seu perfil no ConectaObra '
        'e gostaria de conversar sobre seus serviços.',
      );

      final url = Uri.parse(
        'https://wa.me/$numeros?text=$mensagem',
      );

      final sucesso = await launchUrl(
        url,
        mode: LaunchMode.platformDefault,
      );

      if (!sucesso && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível abrir o WhatsApp.'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro ao abrir o WhatsApp.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _abrindoWhatsApp = false;
        });
      }
    }
  }

  Future<void> _solicitarServico() async {
    final profissional = _profissional;

    if (profissional == null || !_ehCliente) {
      return;
    }

    if (profissional.categorias.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Este profissional não possui categorias disponíveis.',
          ),
        ),
      );
      return;
    }

    final solicitacao = await Navigator.of(context).push<SolicitacaoServico>(
      MaterialPageRoute(
        builder: (_) => CriarSolicitacaoScreen(
          profissional: profissional,
        ),
      ),
    );

    if (!mounted || solicitacao == null) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetalheSolicitacaoScreen(
          solicitacaoId: solicitacao.id,
        ),
      ),
    );
  }

  Widget _construirFoto(String? fotoUrl) {
    final url = ApiConfig.resolverUrlImagem(fotoUrl);

    if (url.isEmpty) {
      return CircleAvatar(
        radius: 65,
        backgroundColor: Colors.blueGrey.shade100,
        child: const Icon(
          Icons.person,
          size: 75,
          color: Colors.blueGrey,
        ),
      );
    }

    return ClipOval(
      child: Image.network(
        url,
        width: 130,
        height: 130,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return CircleAvatar(
            radius: 65,
            backgroundColor: Colors.blueGrey.shade100,
            child: const Icon(
              Icons.person,
              size: 75,
              color: Colors.blueGrey,
            ),
          );
        },
      ),
    );
  }

  Widget _construirCartao({
    required String titulo,
    required Widget conteudo,
    IconData? icone,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icone != null) ...[
                  Icon(icone, size: 21),
                  const SizedBox(width: 8),
                ],
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            conteudo,
          ],
        ),
      ),
    );
  }

  String _formatarDataAvaliacao(DateTime data) {
    final local = data.toLocal();

    final dia = local.day.toString().padLeft(2, '0');
    final mes = local.month.toString().padLeft(2, '0');

    return '$dia/$mes/${local.year}';
  }

  Future<void> _carregarMaisAvaliacoes() async {
    final resumoAtual = _resumoAvaliacoes;

    if (resumoAtual == null ||
        !resumoAtual.temMais ||
        _carregandoMaisAvaliacoes) {
      return;
    }

    setState(() {
      _carregandoMaisAvaliacoes = true;
    });

    try {
      final proximaPagina = await _avaliacoesService.listarPorProfissional(
        profissionalId: widget.profissionalId,
        pagina: resumoAtual.paginaAtual + 1,
        tamanho: 5,
      );

      if (!mounted) return;

      // Evita adicionar avaliações repetidas.
      final idsExistentes =
          resumoAtual.avaliacoes.map((avaliacao) => avaliacao.id).toSet();

      final novasAvaliacoes = proximaPagina.avaliacoes
          .where((avaliacao) => !idsExistentes.contains(avaliacao.id))
          .toList();

      setState(() {
        _resumoAvaliacoes = ResumoAvaliacoes(
          media: proximaPagina.media,
          totalAvaliacoes: proximaPagina.totalAvaliacoes,
          avaliacoes: [
            ...resumoAtual.avaliacoes,
            ...novasAvaliacoes,
          ],
          totalPaginas: proximaPagina.totalPaginas,
          paginaAtual: proximaPagina.paginaAtual,
          temMais: proximaPagina.temMais,
        );
      });
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível carregar mais avaliações.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _carregandoMaisAvaliacoes = false;
        });
      }
    }
  }

  Widget _construirAvaliacoes() {
    final resumo = _resumoAvaliacoes;

    Widget conteudo;

    if (_falhaCarregarAvaliacoes) {
      conteudo = const Text(
        'Não foi possível carregar as avaliações. '
        'Atualize o perfil para tentar novamente.',
      );
    } else if (resumo == null) {
      conteudo = const Center(
        child: CircularProgressIndicator(),
      );
    } else if (resumo.totalAvaliacoes == 0) {
      conteudo = const Text(
        'Este profissional ainda não recebeu avaliações.',
        style: TextStyle(height: 1.5),
      );
    } else {
      conteudo = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                resumo.media.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: List.generate(5, (index) {
                        final posicao = index + 1;

                        IconData icone;

                        if (resumo.media >= posicao) {
                          icone = Icons.star;
                        } else if (resumo.media >= posicao - 0.5) {
                          icone = Icons.star_half;
                        } else {
                          icone = Icons.star_border;
                        }

                        return Icon(
                          icone,
                          color: Colors.amber,
                          size: 23,
                        );
                      }),
                    ),
                    Text(
                      '${resumo.totalAvaliacoes} '
                      '${resumo.totalAvaliacoes == 1 ? 'avaliação' : 'avaliações'}',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          ...resumo.avaliacoes.asMap().entries.map((entry) {
            final index = entry.key;
            final avaliacao = entry.value;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (index > 0) const Divider(height: 24),
                Row(
                  children: [
                    ...List.generate(5, (estrela) {
                      return Icon(
                        estrela < avaliacao.nota
                            ? Icons.star
                            : Icons.star_border,
                        color: Colors.amber,
                        size: 20,
                      );
                    }),
                    const Spacer(),
                    Text(
                      _formatarDataAvaliacao(avaliacao.criadaEm),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  avaliacao.comentario?.isNotEmpty == true
                      ? avaliacao.comentario!
                      : 'Avaliação sem comentário.',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            );
          }),
          if (resumo.totalPaginas > 1) ...[
            const SizedBox(height: 12),
            Text(
              'Exibindo ${resumo.avaliacoes.length} '
              'de ${resumo.totalAvaliacoes} avaliações.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
          if (resumo.temMais) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed:
                    _carregandoMaisAvaliacoes ? null : _carregarMaisAvaliacoes,
                icon: _carregandoMaisAvaliacoes
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.expand_more),
                label: Text(
                  _carregandoMaisAvaliacoes
                      ? 'Carregando...'
                      : 'Carregar mais avaliações',
                ),
              ),
            ),
          ],
        ],
      );
    }

    return _construirCartao(
      titulo: 'Avaliações dos clientes',
      icone: Icons.star_outline,
      conteudo: conteudo,
    );
  }

  Widget _construirConteudo() {
    if (_carregando) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_erro != null || _profissional == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 50,
                color: Colors.red,
              ),
              const SizedBox(height: 12),
              Text(
                _erro ?? 'Profissional não encontrado.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _carregarDetalhes,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    final profissional = _profissional!;

    final localizacao = [
      profissional.municipio,
      profissional.uf,
    ].where((item) => item != null && item.isNotEmpty).join(' - ');

    final telefoneDisponivel =
        profissional.whatsappE164?.trim().isNotEmpty == true;

    return RefreshIndicator(
      onRefresh: _carregarDetalhes,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  _construirFoto(profissional.fotoUrl),
                  const SizedBox(height: 16),
                  Text(
                    profissional.nome,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Chip(
                    avatar: const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 18,
                    ),
                    label: const Text('Perfil ativo'),
                  ),
                  if (localizacao.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: Colors.grey,
                          size: 18,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(localizacao),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          _construirCartao(
            titulo: 'Sobre o profissional',
            icone: Icons.person_outline,
            conteudo: Text(
              profissional.descricao?.isNotEmpty == true
                  ? profissional.descricao!
                  : 'Nenhuma apresentação cadastrada.',
              style: const TextStyle(
                fontSize: 15,
                height: 1.6,
              ),
            ),
          ),
          _construirCartao(
            titulo: 'Especialidades',
            icone: Icons.handyman_outlined,
            conteudo: profissional.categorias.isEmpty
                ? const Text('Nenhuma especialidade cadastrada.')
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: profissional.categorias.map((categoria) {
                      return Chip(
                        avatar: const Icon(
                          Icons.construction,
                          size: 17,
                        ),
                        label: Text(categoria.nome),
                      );
                    }).toList(),
                  ),
          ),
          _construirAvaliacoes(),
          _construirCartao(
            titulo: 'Localização',
            icone: Icons.location_on_outlined,
            conteudo: Text(
              localizacao.isEmpty ? 'Localização não informada.' : localizacao,
              style: const TextStyle(fontSize: 15),
            ),
          ),
          _construirCartao(
            titulo: 'Contato',
            icone: Icons.phone_outlined,
            conteudo: telefoneDisponivel
                ? Text(
                    profissional.whatsappE164!,
                    style: const TextStyle(fontSize: 15),
                  )
                : const Text('WhatsApp não informado.'),
          ),
          if (_ehCliente) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 54,
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _solicitarServico,
                icon: const Icon(Icons.assignment_outlined),
                label: const Text('Solicitar serviço'),
              ),
            ),
          ],
          const SizedBox(height: 8),
          SizedBox(
            height: 54,
            child: ElevatedButton.icon(
              onPressed: !telefoneDisponivel || _abrindoWhatsApp
                  ? null
                  : _abrirWhatsApp,
              icon: _abrindoWhatsApp
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.chat_outlined),
              label: Text(
                _abrindoWhatsApp
                    ? 'Abrindo WhatsApp...'
                    : 'Conversar pelo WhatsApp',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16834B),
                foregroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil do profissional'),
      ),
      body: _construirConteudo(),
    );
  }
}
