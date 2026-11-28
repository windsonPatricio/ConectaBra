import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../data/solicitacoes_service.dart';
import '../domain/solicitacao_servico.dart';
import 'detalhe_solicitacao_screen.dart';

class MinhasSolicitacoesScreen extends StatefulWidget {
  const MinhasSolicitacoesScreen({super.key});

  @override
  State<MinhasSolicitacoesScreen> createState() =>
      _MinhasSolicitacoesScreenState();
}

class _MinhasSolicitacoesScreenState extends State<MinhasSolicitacoesScreen> {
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

    return '$dia/$mes/$ano às $hora:$minuto';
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

  Widget _construirCartao(SolicitacaoServico solicitacao) {
    final cor = _corStatus(solicitacao.status);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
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
                  Expanded(
                    child: Text(
                      solicitacao.categoriaNome,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Chip(
                        label: Text(
                          _nomeStatus(solicitacao.status),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        backgroundColor: cor,
                        side: BorderSide.none,
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 18,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _nomeOutraParte(solicitacao),
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 18,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(solicitacao.localServico),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                solicitacao.descricao,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 15,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Criada em ${_formatarData(solicitacao.criadaEm)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 16),
              Text(
                _erro!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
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

    if (_solicitacoes.isEmpty) {
      return RefreshIndicator(
        onRefresh: _carregarSolicitacoes,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 100),
            Icon(
              Icons.assignment_outlined,
              size: 72,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 20),
            const Text(
              'Nenhuma solicitação encontrada',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _tipoUsuario == 'PROFISSIONAL'
                  ? 'Quando receber pedidos, eles aparecerão aqui.'
                  : 'Quando você solicitar um serviço, ele aparecerá aqui.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _carregarSolicitacoes,
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Text(
            '${_solicitacoes.length} solicitação(ões)',
            style: TextStyle(
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          ..._solicitacoes.map(_construirCartao),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titulo()),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: _carregando ? null : _carregarSolicitacoes,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _construirConteudo(),
    );
  }
}
