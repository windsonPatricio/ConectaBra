
import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../data/solicitacoes_service.dart';
import '../domain/solicitacao_servico.dart';
import 'detalhe_solicitacao_screen.dart';

class MinhasSolicitacoesScreen extends StatefulWidget {
  const MinhasSolicitacoesScreen({super.key});

  @override
  State<MinhasSolicitacoesScreen> createState() =>
      _MinhasSolicitacoesScreenState();
}

class _MinhasSolicitacoesScreenState
    extends State<MinhasSolicitacoesScreen> {
  final SolicitacoesService _service = SolicitacoesService();

  List<SolicitacaoServico> _solicitacoes = [];

  String? _tipoUsuario;
  String? _erro;

  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregarSolicitacoes();
  }

  Future<void> _carregarSolicitacoes() async {
    if (!mounted) return;

    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final tipo = await _service.obterTipoUsuario();

      if (tipo == 'CLIENTE') {
        final pagina = await _service.listarMinhas();
        _solicitacoes = pagina.content;
      } else if (tipo == 'PROFISSIONAL') {
        final pagina = await _service.listarRecebidas();
        _solicitacoes = pagina.content;
      } else {
        throw const FormatException(
          'Esta área está disponível para clientes e profissionais.',
        );
      }

      _tipoUsuario = tipo;
    } catch (e) {
      _erro = _mensagemErro(e);
    } finally {
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  String _mensagemErro(Object erro) {
    if (erro is ApiException && erro.body is Map) {
      final mensagem = erro.body['message'];

      if (mensagem is String && mensagem.isNotEmpty) {
        return mensagem;
      }
    }

    if (erro is FormatException) {
      return erro.message;
    }

    return 'Não foi possível carregar as solicitações. '
        'Verifique sua conexão e tente novamente.';
  }

  String _titulo() {
    if (_tipoUsuario == 'PROFISSIONAL') {
      return 'Solicitações recebidas';
    }

    return 'Minhas solicitações';
  }

  String _nomeOutraParte(SolicitacaoServico solicitacao) {
    if (_tipoUsuario == 'PROFISSIONAL') {
      return solicitacao.clienteNome;
    }

    return solicitacao.profissionalNome;
  }

  String _formatarData(DateTime data) {
    final local = data.toLocal();

    final dia = local.day.toString().padLeft(2, '0');
    final mes = local.month.toString().padLeft(2, '0');
    final ano = local.year.toString();

    final hora = local.hour.toString().padLeft(2, '0');
    final minuto = local.minute.toString().padLeft(2, '0');

    return '$dia/$mes/$ano Ã s $hora:$minuto';
  }

  Color _corStatus(String status) {
    switch (status) {
      case 'PENDENTE':
        return const Color(0xFFBA8227);

      case 'ACEITA':
        return const Color(0xFF3769AC);

      case 'RECUSADA':
        return const Color(0xFFA33424);

      case 'EM_NEGOCIACAO':
        return const Color(0xFF7757AB);

      case 'EM_EXECUCAO':
        return const Color(0xFF24758A);

      case 'AGUARDANDO_CONFIRMACAO':
        return const Color(0xFFBA8227);

      case 'CONCLUIDA':
        return const Color(0xFF2E8962);

      case 'CANCELADA':
        return const Color(0xFF64748B);

      default:
        return AppTheme.textSecondary;
    }
  }

  Color _fundoStatus(String status) {
    switch (status) {
      case 'PENDENTE':
      case 'AGUARDANDO_CONFIRMACAO':
        return const Color(0xFFFFF3DC);

      case 'ACEITA':
        return const Color(0xFFE7F0FF);

      case 'RECUSADA':
        return const Color(0xFFFFF0ED);

      case 'EM_NEGOCIACAO':
        return const Color(0xFFF0EAFF);

      case 'EM_EXECUCAO':
        return const Color(0xFFE2F0F3);

      case 'CONCLUIDA':
        return const Color(0xFFE4F5ED);

      case 'CANCELADA':
        return const Color(0xFFEEF0F2);

      default:
        return const Color(0xFFF1F3F5);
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

  Widget _seloStatus(String status) {
    final cor = _corStatus(status);
    final fundo = _fundoStatus(status);

    return Container(
      constraints: const BoxConstraints(maxWidth: 145),
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _nomeStatus(status),
        textAlign: TextAlign.center,
        style: TextStyle(
          color: cor,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _linhaInformacao({
    required IconData icone,
    required String texto,
    Color cor = AppTheme.teal,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: cor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(
            icone,
            size: 17,
            color: cor,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              texto,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _construirCartao(SolicitacaoServico solicitacao) {
    return Card(
      color: AppTheme.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppTheme.border),
      ),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => DetalheSolicitacaoScreen(
                solicitacaoId: solicitacao.id,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F0FF),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.assignment_outlined,
                      color: Color(0xFF3769AC),
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        solicitacao.categoriaNome,
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Align(
                      alignment: Alignment.topRight,
                      child: _seloStatus(solicitacao.status),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 17),

              _linhaInformacao(
                icone: Icons.person_outline,
                texto: _nomeOutraParte(solicitacao),
                cor: AppTheme.primary,
              ),

              const SizedBox(height: 11),

              _linhaInformacao(
                icone: Icons.location_on_outlined,
                texto: solicitacao.localServico,
                cor: AppTheme.teal,
              ),

              const SizedBox(height: 15),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  solicitacao.descricao,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),

              const SizedBox(height: 14),

              const Divider(height: 1),

              const SizedBox(height: 12),

              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 15,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Criada em ${_formatarData(solicitacao.criadaEm)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: AppTheme.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _construirCabecalhoLista() {
    final quantidade = _solicitacoes.length;
    final descricao = quantidade == 1
        ? '1 solicitação encontrada'
        : '$quantidade solicitações encontradas';

    return Container(
      margin: const EdgeInsets.only(bottom: 17),
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 13,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.format_list_bulleted,
            color: AppTheme.primary,
            size: 21,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              descricao,
              style: const TextStyle(
                color: AppTheme.navy,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3DC),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$quantidade',
              style: const TextStyle(
                color: Color(0xFF9B762F),
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirCarregamento() {
    return const Center(
      child: CircularProgressIndicator(
        color: AppTheme.primary,
      ),
    );
  }

  Widget _construirErro() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0ED),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.cloud_off_outlined,
                size: 38,
                color: AppTheme.error,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              _erro!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _carregarSolicitacoes,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirListaVazia() {
    return RefreshIndicator(
      color: AppTheme.primary,
      backgroundColor: Colors.white,
      onRefresh: _carregarSolicitacoes,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        children: [
          const SizedBox(height: 85),
          Center(
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3DC),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Icon(
                Icons.assignment_outlined,
                size: 55,
                color: Color(0xFFBA8227),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Nenhuma solicitação encontrada',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.navy,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _tipoUsuario == 'PROFISSIONAL'
                ? 'Quando receber pedidos, eles aparecerão aqui.'
                : 'Quando você solicitar um serviço, ele aparecerá aqui.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirConteudo() {
    if (_carregando) {
      return _construirCarregamento();
    }

    if (_erro != null) {
      return _construirErro();
    }

    if (_solicitacoes.isEmpty) {
      return _construirListaVazia();
    }

    return RefreshIndicator(
      color: AppTheme.primary,
      backgroundColor: Colors.white,
      onRefresh: _carregarSolicitacoes,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _construirCabecalhoLista(),
          ..._solicitacoes.map(_construirCartao),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titulo(),
          style: const TextStyle(
            color: AppTheme.navy,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: _carregando ? null : _carregarSolicitacoes,
            icon: const Icon(
              Icons.refresh,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: _construirConteudo(),
    );
  }
}

