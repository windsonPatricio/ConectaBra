
import 'package:flutter/material.dart';

import '../data/auth_service.dart';
import '../../../core/network/api_client.dart';
import '../../home/presentation/home_screen.dart';

import '../../../core/theme/app_theme.dart';

class CadastroScreen extends StatefulWidget {
  const CadastroScreen({super.key});

  @override
  State<CadastroScreen> createState() => _CadastroScreenState();
}

class _CadastroScreenState extends State<CadastroScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nomeController = TextEditingController();
  final _emailController = TextEditingController();
  final _telefoneController = TextEditingController();
  final _senhaController = TextEditingController();
  final _confirmarSenhaController = TextEditingController();

  final _authService = AuthService();

  String _tipo = 'CLIENTE';

  bool _carregando = false;
  bool _mostrarSenha = false;
  bool _mostrarConfirmacao = false;

  @override
  void dispose() {
    _nomeController.dispose();
    _emailController.dispose();
    _telefoneController.dispose();
    _senhaController.dispose();
    _confirmarSenhaController.dispose();
    _authService.close();
    super.dispose();
  }

  Future<void> _cadastrar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _carregando = true;
    });

    try {
      await _authService.cadastrar(
        nome: _nomeController.text,
        email: _emailController.text,
        telefone: _telefoneController.text,
        senha: _senhaController.text,
        tipo: _tipo,
      );

      final usuario = await _authService.obterUsuarioAtual();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Conta criada com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => HomeScreen(usuario: usuario),
        ),
        (route) => false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;

      final mensagem = switch (e.statusCode) {
        400 => 'Confira os dados informados.',
        409 => 'Este e-mail já está cadastrado.',
        403 => 'Não foi possível criar esta conta.',
        _ => 'Não foi possível realizar o cadastro. Tente novamente.',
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
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Criar conta'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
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
                              Icons.construction,
                              size: 38,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Junte-se ao ConectaObra',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 9),
                          const Text(
                            'Crie sua conta e comece a conectar oportunidades.',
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
                    Text(
                      'Seus dados',
                      style: tema.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 18),

                    TextFormField(
                      controller: _nomeController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      maxLength: 120,
                      decoration: _decoracaoCampo(
                        label: 'Nome completo',
                        icone: Icons.person_outline,
                      ),
                      validator: (valor) {
                        if (valor == null || valor.trim().isEmpty) {
                          return 'Informe seu nome.';
                        }

                        if (valor.trim().length > 120) {
                          return 'O nome deve ter até 120 caracteres.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      maxLength: 254,
                      decoration: _decoracaoCampo(
                        label: 'E-mail',
                        icone: Icons.email_outlined,
                      ),
                      validator: (valor) {
                        if (valor == null || valor.trim().isEmpty) {
                          return 'Informe seu e-mail.';
                        }

                        final email = valor.trim();
                        final formatoValido =
                            RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(email);

                        if (!formatoValido) {
                          return 'Informe um e-mail válido.';
                        }

                        if (email.length > 254) {
                          return 'O e-mail deve ter até 254 caracteres.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _telefoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      maxLength: 20,
                      decoration: _decoracaoCampo(
                        label: 'Telefone',
                        hint: 'DDD + número',
                        icone: Icons.phone_outlined,
                      ),
                      validator: (valor) {
                        if (valor == null || valor.trim().isEmpty) {
                          return 'Informe seu telefone.';
                        }

                        if (valor.trim().length > 20) {
                          return 'O telefone deve ter até 20 caracteres.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      initialValue: _tipo,
                      isExpanded: true,
                      icon: const Icon(
                        Icons.expand_more,
                        color: AppTheme.teal,
                      ),
                      dropdownColor: AppTheme.surface,
                      decoration: _decoracaoCampo(
                        label: 'Tipo de conta',
                        icone: Icons.account_circle_outlined,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'CLIENTE',
                          child: Text('Cliente'),
                        ),
                        DropdownMenuItem(
                          value: 'PROFISSIONAL',
                          child: Text('Profissional'),
                        ),
                      ],
                      onChanged: _carregando
                          ? null
                          : (valor) {
                              if (valor != null) {
                                setState(() {
                                  _tipo = valor;
                                });
                              }
                            },
                      validator: (valor) {
                        if (valor == null) {
                          return 'Selecione o tipo de conta.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 28),

                    Text(
                      'Segurança da conta',
                      style: tema.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 18),

                    TextFormField(
                      controller: _senhaController,
                      obscureText: !_mostrarSenha,
                      textInputAction: TextInputAction.next,
                      maxLength: 72,
                      decoration: _decoracaoCampo(
                        label: 'Senha',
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
                          return 'Informe uma senha.';
                        }

                        if (valor.length < 8) {
                          return 'A senha deve ter pelo menos 8 caracteres.';
                        }

                        if (valor.length > 72) {
                          return 'A senha deve ter até 72 caracteres.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _confirmarSenhaController,
                      obscureText: !_mostrarConfirmacao,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _cadastrar(),
                      decoration: _decoracaoCampo(
                        label: 'Confirmar senha',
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
                          return 'Confirme sua senha.';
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
                        onPressed: _carregando ? null : _cadastrar,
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
                                  Icon(Icons.person_add_alt_1),
                                  SizedBox(width: 10),
                                  Text(
                                    'CRIAR MINHA CONTA',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),

                    const SizedBox(height: 16),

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
                      child: const Text('Já tenho uma conta. Entrar'),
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
