
import 'package:flutter/material.dart';

import '../data/auth_service.dart';
import '../../../core/network/api_client.dart';
import 'redefinir_senha_screen.dart';

import '../../../core/theme/app_theme.dart';

class EsqueciSenhaScreen extends StatefulWidget {
  const EsqueciSenhaScreen({
    super.key,
    this.emailInicial = '',
  });

  final String emailInicial;

  @override
  State<EsqueciSenhaScreen> createState() => _EsqueciSenhaScreenState();
}

class _EsqueciSenhaScreenState extends State<EsqueciSenhaScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  final _authService = AuthService();

  bool _carregando = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(
      text: widget.emailInicial,
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _authService.close();
    super.dispose();
  }

  Future<void> _solicitarCodigo() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _carregando = true;
    });

    final email = _emailController.text.trim();

    try {
      await _authService.solicitarRecuperacaoSenha(
        email: email,
      );

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => RedefinirSenhaScreen(
            email: email,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;

      final mensagem = switch (e.statusCode) {
        400 => 'Informe um endereço de e-mail válido.',
        _ => 'Não foi possível processar sua solicitação. Tente novamente.',
      };

      _mostrarErro(mensagem);
    } catch (_) {
      if (!mounted) return;

      _mostrarErro(
        'Não foi possível conectar ao ConectaObra. '
        'Verifique sua conexão e tente novamente.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  void _mostrarErro(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensagem),
        backgroundColor: Colors.red.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recuperar senha'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 28,
                      ),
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
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: const BoxDecoration(
                              color: AppTheme.gold,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.lock_reset_outlined,
                              size: 38,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Esqueceu sua senha?',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Informe o e-mail cadastrado no ConectaObra. '
                            'Se existir uma conta ativa associada a ele, '
                            'enviaremos um código de recuperação.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: Color(0xFFE2E8ED),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autocorrect: false,
                      enabled: !_carregando,
                      onFieldSubmitted: (_) => _solicitarCodigo(),
                      decoration: InputDecoration(
                      labelText: 'E-mail cadastrado',
                      hintText: 'seuemail@exemplo.com',
                      prefixIcon: const Icon(
                        Icons.email_outlined,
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
                    ),
                      validator: (valor) {
                        if (valor == null || valor.trim().isEmpty) {
                          return 'Informe seu e-mail.';
                        }

                        final valido = RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(valor.trim());

                        if (!valido) {
                          return 'Informe um e-mail válido.';
                        }

                        if (valor.trim().length > 254) {
                          return 'O e-mail deve ter até 254 caracteres.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 56,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: AppTheme.border,
                          disabledForegroundColor: AppTheme.textSecondary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _carregando ? null : _solicitarCodigo,
                        child: _carregando
                            ? const SizedBox(
                                height: 23,
                                width: 23,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.mark_email_read_outlined),
                                  SizedBox(width: 10),
                                  Text(
                                    'ENVIAR CÓDIGO',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: _carregando
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Voltar para o login'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
