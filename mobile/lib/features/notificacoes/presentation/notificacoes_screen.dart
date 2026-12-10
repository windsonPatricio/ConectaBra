import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../solicitacoes/presentation/detalhe_solicitacao_screen.dart';

import '../data/notificacoes_service.dart';
import '../domain/notificacao.dart';

import '../../../core/theme/app_theme.dart';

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
      margin: const EdgeInsets.only(bottom: 12),
      color: naoLida ? AppTheme.background : AppTheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: naoLida
              ? AppTheme.teal.withValues(alpha: 0.25)
              : AppTheme.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: abrindo ? null : () => _abrirNotificacao(notificacao),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: naoLida
                      ? AppTheme.primary
                      : AppTheme.background,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  _iconeNotificacao(notificacao.tipo),
                  color: naoLida
                      ? Colors.white
                      : AppTheme.teal,
                  size: 23,
                ),
              ),

              const SizedBox(width: 13),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notificacao.titulo,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: naoLida
                            ? FontWeight.bold
                            : FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),

                    const SizedBox(height: 7),

                    Text(
                      notificacao.mensagem,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppTheme.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [
                        const Icon(
                          Icons.access_time,
                          size: 14,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            _formatarData(notificacao.criadaEm),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                        if (naoLida)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.gold.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'NOVA',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.warning,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              if (abrindo)
                const SizedBox(
                  width: 21,
                  height: 21,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              else
                const Icon(
                  Icons.chevron_right,
                  color: AppTheme.textSecondary,
                  size: 21,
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
                    size: 36,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Não foi possível carregar as notificações',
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
                    height: 1.4,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _carregarInicial,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Tentar novamente'),
                  ),
                ),
              ],
            ),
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
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.notifications_active_outlined,
                    color: Colors.white,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Central de notificações',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _naoLidas == 0
                            ? 'Você está em dia!'
                            : 'Você tem $_naoLidas '
                                '${_naoLidas == 1 ? 'notificação não lida' : 'notificações não lidas'}.',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_naoLidas > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    constraints: const BoxConstraints(minWidth: 34),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.gold,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _naoLidas > 99 ? '99+' : '$_naoLidas',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppTheme.navy,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_naoLidas > 0) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  foregroundColor: AppTheme.primary,
                  side: const BorderSide(color: AppTheme.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: _marcandoTodas
                    ? null
                    : _marcarTodasComoLidas,
                icon: _marcandoTodas
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.done_all),
                label: Text(
                  _marcandoTodas
                      ? 'Atualizando notificações...'
                      : 'Marcar todas como lidas',
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          if (_notificacoes.isEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 18),
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 38,
              ),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      size: 42,
                      color: AppTheme.teal,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Tudo tranquilo por aqui!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Você ainda não possui notificações. '
                    'Quando houver novidades sobre seus serviços, '
                    'elas aparecerão aqui.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: AppTheme.textSecondary,
                    ),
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
