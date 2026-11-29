import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/animated_widgets.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_logo.dart';
import '../../home/presentation/main_scaffold.dart';
import '../../canvas/presentation/canvas_connect_dialog.dart';

class LoginScreen extends StatefulWidget {
  final AppState appState;

  const LoginScreen({Key? key, required this.appState}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController(text: 'estudiante@uni.edu.pe');
  final _passwordController = TextEditingController(text: 'clave_segura_2026');
  final _nameController = TextEditingController(text: 'Alex R.');
  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _isSignUp = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 400));

    final success = await widget.appState.loginWithCredentials(
      email: _emailController.text,
      password: _passwordController.text,
      name: _isSignUp ? _nameController.text : null,
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Contraseña incorrecta. Inténtalo de nuevo.'),
            duration: Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => MainScaffold(appState: widget.appState),
        ),
      );
    }
  }

  Future<void> _handleGuestAccess() async {
    setState(() => _isLoading = true);
    await widget.appState.loginAsGuest();
    if (mounted) {
      setState(() => _isLoading = false);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => MainScaffold(appState: widget.appState),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgSand,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Logo & Brand Header
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 0),
                    child: Center(
                      child: AppLogo(
                        size: 72,
                        showWordmark: true,
                        showTagline: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Role Badge
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 140),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.primary.withOpacity(0.2)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.verified_user_outlined, size: 16, color: AppTheme.primary),
                          SizedBox(width: 6),
                          Text(
                            'Acceso Seguro para Estudiantes Universitarios',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Card Form
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 180),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceCard,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppTheme.borderSubtle),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isSignUp ? 'Crear Cuenta Institucional' : 'Iniciar Sesión',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textMain,
                            ),
                          ),
                          const SizedBox(height: 14),

                          if (_isSignUp) ...[
                            TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(
                                labelText: 'Nombre Completo',
                                prefixIcon: Icon(Icons.person_outline, size: 20),
                              ),
                              validator: (v) =>
                                  v == null || v.trim().isEmpty ? 'Ingresa tu nombre' : null,
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Email
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Correo Institucional',
                              hintText: 'alumno@universidad.edu.pe',
                              prefixIcon: Icon(Icons.school_outlined, size: 20),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Ingresa tu correo universitario';
                              }
                              if (!v.contains('@')) {
                                return 'Ingresa un correo válido';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),

                          // Password
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'Contraseña de Acceso',
                              prefixIcon: const Icon(Icons.lock_outline, size: 20),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                  size: 20,
                                  color: AppTheme.textSub,
                                ),
                                onPressed: () {
                                  setState(() => _obscurePassword = !_obscurePassword);
                                },
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.length < 6) {
                                return 'Mínimo 6 caracteres';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 8),

                          // Security notice badge
                          Row(
                            children: const [
                              Icon(Icons.shield_outlined, size: 12, color: AppTheme.healthWater),
                              SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  'Cifrado SHA-256: Tus claves nunca se guardan en texto plano.',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.textSub,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          // Submit Button
                          AppButton(
                            text: _isSignUp
                                ? 'Registrarme (+100 XP)'
                                : 'Entrar como Estudiante Institucional',
                            isLoading: _isLoading,
                            width: double.infinity,
                            onTap: _handleLogin,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Toggle Sign In / Sign Up
                  Center(
                    child: AppButton.text(
                      text: _isSignUp
                          ? '¿Ya tienes cuenta? Inicia Sesión'
                          : '¿Nuevo estudiante? Regístrate aquí',
                      height: 40,
                      onTap: () => setState(() => _isSignUp = !_isSignUp),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Divider
                  Row(
                    children: const [
                      Expanded(child: Divider(color: AppTheme.borderSubtle)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          'O OTRAS OPCIONES',
                          style: TextStyle(fontSize: 10, color: AppTheme.textSub, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Expanded(child: Divider(color: AppTheme.borderSubtle)),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Canvas LMS Quick Connect
                  BounceTap(
                    onTap: () async {
                      await showDialog(
                        context: context,
                        builder: (_) => CanvasConnectDialog(appState: widget.appState),
                      );
                      if (widget.appState.canvasService.isConnected && mounted) {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => MainScaffold(appState: widget.appState),
                          ),
                        );
                      }
                    },
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.canvasBrand.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.canvasBrand.withOpacity(0.2)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.school, size: 18, color: AppTheme.canvasBrand),
                          SizedBox(width: 8),
                          Text(
                            'Sincronizar directamente con Canvas LMS',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.canvasBrand,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Guest Mode Access
                  BounceTap(
                    onTap: _handleGuestAccess,
                    child: Container(
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.person_outline, size: 18, color: AppTheme.textSub),
                          SizedBox(width: 8),
                          Text(
                            'Continuar como Estudiante Invitado (Modo Local)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSub,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
