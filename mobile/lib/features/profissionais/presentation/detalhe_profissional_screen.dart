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

import '../../../core/theme/app_theme.dart';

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

    Widget fotoPadrao() {
      return Container(
        width: 130,
        height: 130,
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

    if (url.isEmpty) {
      return fotoPadrao();
    }

    return ClipOval(
      child: Image.network(
        url,
        width: 130,
        height: 130,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fotoPadrao(),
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
      color: AppTheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppTheme.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icone != null) ...[
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      icone,
                      size: 20,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(width: 11),
                ],
                Expanded(
                  child: Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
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
      conteudo = Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.background,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          children: [
            Icon(
              Icons.info_outline,
              color: AppTheme.warning,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Não foi possível carregar as avaliações. '
                'Atualize o perfil para tentar novamente.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    } else if (resumo == null) {
      conteudo = const Center(
        child: CircularProgressIndicator(),
      );
    } else if (resumo.totalAvaliacoes == 0) {
      conteudo = Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppTheme.background,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.star_outline,
              size: 42,
              color: AppTheme.gold,
            ),
            SizedBox(height: 10),
            Text(
              'Ainda sem avaliações',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Este profissional ainda não recebeu avaliações dos clientes.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      );
    } else {
      conteudo = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: AppTheme.border),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    resumo.media.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 15),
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
                            color: AppTheme.gold,
                            size: 21,
                          );
                        }),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '${resumo.totalAvaliacoes} '
                        '${resumo.totalAvaliacoes == 1 ? 'avaliação' : 'avaliações'}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Média das avaliações',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'Comentários dos clientes',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),

          const SizedBox(height: 12),

          ...resumo.avaliacoes.map((avaliacao) {
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(5, (estrela) {
                          return Icon(
                            estrela < avaliacao.nota
                                ? Icons.star
                                : Icons.star_border,
                            color: AppTheme.gold,
                            size: 19,
                          );
                        }),
                      ),
                      Text(
                        _formatarDataAvaliacao(avaliacao.criadaEm),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    avaliacao.comentario?.isNotEmpty == true
                        ? avaliacao.comentario!
                        : 'Avaliação sem comentário.',
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }),

          if (resumo.totalPaginas > 1) ...[
            const SizedBox(height: 4),
            Center(
              child: Text(
                'Exibindo ${resumo.avaliacoes.length} '
                'de ${resumo.totalAvaliacoes} avaliações',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          ],

          if (resumo.temMais) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  foregroundColor: AppTheme.primary,
                  side: const BorderSide(color: AppTheme.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _carregandoMaisAvaliacoes
                    ? null
                    : _carregarMaisAvaliacoes,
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
          Container(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.navy,
                  AppTheme.primary,
                ],
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22123449),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppTheme.gold,
                    shape: BoxShape.circle,
                  ),
                  child: _construirFoto(profissional.fotoUrl),
                ),
                const SizedBox(height: 18),

                Text(
                  profissional.nome,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 14),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x26FFFFFF),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: const Color(0x40FFFFFF),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        size: 17,
                        color: AppTheme.gold,
                      ),
                      SizedBox(width: 7),
                      Text(
                        'Perfil ativo',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),

                if (localizacao.isNotEmpty) ...[
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: Color(0xCCFFFFFF),
                        size: 19,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          localizacao,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xE6FFFFFF),
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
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
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _solicitarServico,
                icon: const Icon(Icons.assignment_outlined),
                label: const Text(
                  'Solicitar serviço',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
            SizedBox(
              height: 54,
              width: double.infinity,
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
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.chat_outlined),
                label: Text(
                  _abrindoWhatsApp
                      ? 'Abrindo WhatsApp...'
                      : 'Conversar pelo WhatsApp',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16834B),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppTheme.border,
                  disabledForegroundColor: AppTheme.textSecondary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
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
