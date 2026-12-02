import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../solicitacoes/presentation/detalhe_solicitacao_screen.dart';

import '../data/notificacoes_service.dart';
import '../domain/notificacao.dart';

class NotificacoesScreen extends StatefulWidget {
  const NotificacoesScreen({super.key});

  @override
  State<NotificacoesScreen> createState() => _NotificacoesScreenState();
}

class _NotificacoesScreenState extends State<NotificacoesScreen> {
  final NotificacoesService _service = NotificacoesService();

  List<Notificacao> _notificacoes = [];

  int _naoLidas = 0;
  int _paginaAtual = 0;

  bool _temMais = false;
  bool _carregando = true;
  bool _carregandoMais = false;
  bool _marcandoTodas = false;

  String? _erro;
  String? _abrindoId;

  @override
  void initState() {
    super.initState();
    _carregarInicial();
  }

  @override
  void dispose() {
    _service.close();
    super.dispose();
  }

  Future<void> _carregarInicial() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final pagina = await _service.listar(
        pagina: 0,
        tamanho: 20,
      );

      final quantidade = await _service.contarNaoLidas();

      if (!mounted) return;

      setState(() {
        _notificacoes = pagina.notificacoes;
        _naoLidas = quantidade;
        _paginaAtual = pagina.paginaAtual;
        _temMais = pagina.temMais;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _erro = _mensagemErro(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  Future<void> _carregarMais() async {
    if (_carregandoMais || !_temMais) return;

    setState(() {
      _carregandoMais = true;
    });

    try {
      final pagina = await _service.listar(
        pagina: _paginaAtual + 1,
        tamanho: 20,
      );

      if (!mounted) return;

      final idsExistentes = _notificacoes.map((item) => item.id).toSet();

      final novas = pagina.notificacoes
          .where((item) => !idsExistentes.contains(item.id))
          .toList();

      setState(() {
        _notificacoes = [
          ..._notificacoes,
          ...novas,
        ];

        _paginaAtual = pagina.paginaAtual;
        _temMais = pagina.temMais;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_mensagemErro(e))),
      );
    } finally {
      if (mounted) {
        setState(() {
          _carregandoMais = false;
        });
      }
    }
  }

  Future<void> _marcarTodasComoLidas() async {
    if (_naoLidas == 0 || _marcandoTodas) return;

    setState(() {
      _marcandoTodas = true;
    });

    try {
      await _service.marcarTodasComoLidas();

      if (!mounted) return;

      final agora = DateTime.now();

      setState(() {
        _notificacoes = _notificacoes.map((item) {
          return item.copyWith(
            lida: true,
            lidaEm: item.lida ? item.lidaEm : agora,
          );
        }).toList();

        _naoLidas = 0;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Todas as notificações foram marcadas como lidas.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_mensagemErro(e))),
      );
    } finally {
      if (mounted) {
        setState(() {
          _marcandoTodas = false;
        });
      }
    }
  }

  Future<void> _abrirNotificacao(Notificacao notificacao) async {
    if (_abrindoId != null) return;

    setState(() {
      _abrindoId = notificacao.id;
    });

    try {
      if (!notificacao.lida) {
        final atualizada = await _service.marcarComoLida(
          notificacao.id,
        );

        if (!mounted) return;

        setState(() {
          final indice = _notificacoes.indexWhere(
            (item) => item.id == notificacao.id,
          );

          if (indice >= 0) {
            _notificacoes[indice] = atualizada;
          }

          _naoLidas = (_naoLidas - 1).clamp(0, 999999);
        });
      }

      if (!mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DetalheSolicitacaoScreen(
            solicitacaoId: notificacao.solicitacaoId,
          ),
        ),
      );

      if (mounted) {
        await _carregarInicial();
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_mensagemErro(e))),
      );
    } finally {
      if (mounted) {
        setState(() {
          _abrindoId = null;
        });
      }
    }
  }

  String _mensagemErro(Object erro) {
    if (erro is ApiException && erro.body is Map) {
      return erro.body['message']?.toString() ??
          'Não foi possível realizar a operação.';
    }

    if (erro is FormatException) {
      return erro.message;
    }

    return 'Não foi possível carregar as notificações.';
  }

  String _formatarData(DateTime data) {
    final local = data.toLocal();

    final dia = local.day.toString().padLeft(2, '0');
    final mes = local.month.toString().padLeft(2, '0');
    final hora = local.hour.toString().padLeft(2, '0');
    final minuto = local.minute.toString().padLeft(2, '0');

    return '$dia/$mes/${local.year} às $hora:$minuto';
  }

  IconData _iconeNotificacao(String tipo) {
    switch (tipo) {
      case 'NOVA_SOLICITACAO':
        return Icons.assignment_add;

      case 'SOLICITACAO_ACEITA':
        return Icons.check_circle_outline;

      case 'SOLICITACAO_RECUSADA':
        return Icons.cancel_outlined;

      case 'NEGOCIACAO_INICIADA':
        return Icons.handshake_outlined;

      case 'EXECUCAO_INICIADA':
        return Icons.construction;

      case 'SERVICO_FINALIZADO':
        return Icons.task_alt;

      case 'CONCLUSAO_CONFIRMADA':
        return Icons.verified_outlined;

      case 'SOLICITACAO_CANCELADA':
        return Icons.event_busy;

      default:
        return Icons.notifications_outlined;
    }
  }

  Widget _construirNotificacao(Notificacao notificacao) {
    final naoLida = !notificacao.lida;
    final abrindo = _abrindoId == notificacao.id;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: naoLida
          ? Theme.of(context).colorScheme.primaryContainer.withValues(
                alpha: 0.35,
              )
          : null,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        leading: CircleAvatar(
          backgroundColor: naoLida
              ? Theme.of(context).colorScheme.primaryContainer
              : Colors.grey.shade200,
          child: Icon(
            _iconeNotificacao(notificacao.tipo),
            color: naoLida
                ? Theme.of(context).colorScheme.primary
                : Colors.grey.shade700,
          ),
        ),
        title: Text(
          notificacao.titulo,
          style: TextStyle(
            fontWeight: naoLida ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                notificacao.mensagem,
                style: const TextStyle(height: 1.4),
              ),
              const SizedBox(height: 7),
              Text(
                _formatarData(notificacao.criadaEm),
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        trailing: abrindo
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : naoLida
                ? const Icon(
                    Icons.circle,
                    color: Colors.blue,
                    size: 12,
                  )
                : const Icon(Icons.chevron_right),
        onTap: abrindo ? null : () => _abrirNotificacao(notificacao),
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
                color: Colors.red,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                _erro!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _carregarInicial,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _carregarInicial,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(
                    Icons.notifications_active_outlined,
                    size: 30,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Suas notificações',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          _naoLidas == 0
                              ? 'Você está em dia!'
                              : 'Você tem $_naoLidas '
                                  '${_naoLidas == 1 ? 'notificação não lida' : 'notificações não lidas'}.',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_naoLidas > 0)
                    CircleAvatar(
                      radius: 16,
                      child: Text(
                        '$_naoLidas',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_naoLidas > 0) ...[
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _marcandoTodas ? null : _marcarTodasComoLidas,
                icon: _marcandoTodas
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.done_all),
                label: Text(
                  _marcandoTodas ? 'Atualizando...' : 'Marcar todas como lidas',
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          if (_notificacoes.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 60),
              child: Column(
                children: [
                  Icon(
                    Icons.notifications_none,
                    size: 58,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Nenhuma notificação por enquanto.',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Quando houver novidades, elas aparecerão aqui.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else ...[
            ..._notificacoes.map(_construirNotificacao),
            if (_temMais) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _carregandoMais ? null : _carregarMais,
                icon: _carregandoMais
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.expand_more),
                label: Text(
                  _carregandoMais
                      ? 'Carregando...'
                      : 'Carregar mais notificações',
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificações'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: _carregando ? null : _carregarInicial,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _construirConteudo(),
    );
  }
}
