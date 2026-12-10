
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/auth_service.dart';
import '../../../core/network/api_client.dart';
import 'login_screen.dart';
import '../../../core/theme/app_theme.dart';

class RedefinirSenhaScreen extends StatefulWidget {
  const RedefinirSenhaScreen({
    super.key,
    required this.email,
  });

  final String email;

  @override
  State<RedefinirSenhaScreen> createState() =>
      _RedefinirSenhaScreenState();
}

class _RedefinirSenhaScreenState extends State<RedefinirSenhaScreen> {
  final _formKey = GlobalKey<FormState>();

  final _codigoController = TextEditingController();
  final _senhaController = TextEditingController();
  final _confirmarSenhaController = TextEditingController();

  final _authService = AuthService();

  bool _carregando = false;
  bool _mostrarSenha = false;
  bool _mostrarConfirmacao = false;

  @override
  void dispose() {
    _codigoController.dispose();
    _senhaController.dispose();
    _confirmarSenhaController.dispose();
    _authService.close();
    super.dispose();
  }

  Future<void> _redefinirSenha() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _carregando = true;
    });

    try {
      await _authService.redefinirSenha(
        email: widget.email,
        codigo: _codigoController.text.trim(),
        novaSenha: _senhaController.text,
      );

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(
            Icons.check_circle_outline,
            color: Colors.green,
            size: 48,
          ),
          title: const Text('Senha alterada!'),
          content: const Text(
            'Sua senha foi redefinida com sucesso. '
            'Agora você já pode entrar no ConectaObra '
            'utilizando sua nova senha.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();

                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const LoginScreen(),
                  ),
                  (route) => false,
                );
              },
              child: const Text('IR PARA O LOGIN'),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;

      final mensagem = switch (e.statusCode) {
        400 => 'Código inválido ou expirado. '
            'Confira o código ou solicite uma nova recuperação.',
        500 => 'Não foi possível alterar sua senha. Tente novamente.',
        _ => 'Ocorreu um erro ao redefinir a senha.',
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

  InputDecoration _decoracaoCampo({
    required String label,
    required IconData icone,
    String? hint,
    String? helperText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helperText,
      prefixIcon: Icon(
        icone,
        color: AppTheme.teal,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppTheme.background,
      counterText: '',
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
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nova senha'),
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
                              Icons.password_outlined,
                              size: 38,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Redefinir sua senha',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Informe o código de recuperação enviado para:',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFFE2E8ED),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.email,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.gold,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _codigoController,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      maxLength: 6,
                      enabled: !_carregando,
                      decoration: _decoracaoCampo(
                        label: 'Código de recuperação',
                        hint: '000000',
                        icone: Icons.pin_outlined,
                      ),
                      validator: (valor) {
                        if (valor == null || valor.isEmpty) {
                          return 'Informe o código recebido.';
                        }

                        if (!RegExp(r'^\d{6}$').hasMatch(valor)) {
                          return 'O código deve conter 6 dígitos.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 22),

                    TextFormField(
                      controller: _senhaController,
                      obscureText: !_mostrarSenha,
                      textInputAction: TextInputAction.next,
                      enabled: !_carregando,
                      decoration: _decoracaoCampo(
                        label: 'Nova senha',
                        icone: Icons.lock_outline,
                        helperText: 'Utilize pelo menos 8 caracteres.',
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _mostrarSenha = !_mostrarSenha;
                            });
                          },
                          icon: Icon(
                            _mostrarSenha
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                      ),
                      validator: (valor) {
                        if (valor == null || valor.isEmpty) {
                          return 'Informe a nova senha.';
                        }

                        if (valor.length < 8) {
                          return 'A senha deve ter pelo menos 8 caracteres.';
                        }

                        if (utf8.encode(valor).length > 72) {
                          return 'A senha ultrapassa o limite permitido.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _confirmarSenhaController,
                      obscureText: !_mostrarConfirmacao,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _redefinirSenha(),
                      enabled: !_carregando,
                     decoration: _decoracaoCampo(
                      label: 'Confirmar nova senha',
                      icone: Icons.lock_outline,
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            _mostrarConfirmacao = !_mostrarConfirmacao;
                          });
                        },
                        icon: Icon(
                          _mostrarConfirmacao
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                      ),
                    ),
                      validator: (valor) {
                        if (valor == null || valor.isEmpty) {
                          return 'Confirme sua nova senha.';
                        }

                        if (valor != _senhaController.text) {
                          return 'As senhas não coincidem.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 28),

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
                        onPressed: _carregando ? null : _redefinirSenha,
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
                                  Icon(Icons.lock_reset_outlined),
                                  SizedBox(width: 10),
                                  Text(
                                    'ALTERAR SENHA',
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
                      child: const Text('Voltar'),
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
