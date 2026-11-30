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
  // ── Formularios ────────────────────────────────────────────────
  final _signInKey = GlobalKey<FormState>();
  final _signUpKey = GlobalKey<FormState>();

  final _usernameSignInCtrl = TextEditingController();
  final _passwordSignInCtrl = TextEditingController();

  final _usernameSignUpCtrl = TextEditingController();
  final _passwordSignUpCtrl = TextEditingController();

  bool _obscureSignIn = true;
  bool _obscureSignUp = true;
  bool _isLoading = false;

  // 'login' | 'register'
  String _mode = 'login';

  @override
  void dispose() {
    _usernameSignInCtrl.dispose();
    _passwordSignInCtrl.dispose();
    _usernameSignUpCtrl.dispose();
    _passwordSignUpCtrl.dispose();
    super.dispose();
  }

  void _goToApp() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => MainScaffold(appState: widget.appState)),
    );
  }

  // ── Iniciar sesión ─────────────────────────────────────────────
  Future<void> _handleLogin() async {
    if (!_signInKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final success = await widget.appState.loginWithUsername(
      username: _usernameSignInCtrl.text.trim(),
      password: _passwordSignInCtrl.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Usuario o contraseña incorrectos.'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 3),
      ));
      return;
    }
    _goToApp();
  }

  // ── Crear cuenta ───────────────────────────────────────────────
  Future<void> _handleRegister() async {
    if (!_signUpKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final success = await widget.appState.registerWithUsername(
      username: _usernameSignUpCtrl.text.trim(),
      password: _passwordSignUpCtrl.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Ese usuario ya existe. Elige otro o inicia sesión.'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 3),
      ));
      return;
    }
    _goToApp();
  }

  // ── Olvidé mi contraseña ──────────────────────────────────────
  Future<void> _handleForgotPassword() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Borrar datos locales'),
        content: const Text(
          'Esto eliminará tu cuenta local y todos los datos guardados en este dispositivo. '
          'No se puede deshacer. ¿Continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Borrar todo',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    setState(() => _isLoading = true);
    await widget.appState.clearAllLocalData();
    if (!mounted) return;
    setState(() => _isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Datos borrados. Puedes crear una cuenta nueva.'),
      behavior: SnackBarBehavior.floating,
    ));
  }

  // ── Canvas ─────────────────────────────────────────────────────
  Future<void> _handleCanvas() async {
    await showDialog(
      context: context,
      builder: (_) => CanvasConnectDialog(appState: widget.appState),
    );
    if (widget.appState.canvasService.isConnected && mounted) {
      _goToApp();
    }
  }

  // ── UI ─────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgSand,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Logo
                const FadeSlideIn(
                  delay: Duration(milliseconds: 0),
                  child: Center(
                    child: AppLogo(size: 68, showWordmark: true, showTagline: true),
                  ),
                ),
                const SizedBox(height: 28),

                // Tarjeta principal
                FadeSlideIn(
                  delay: const Duration(milliseconds: 120),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: _mode == 'login' ? _buildLoginCard() : _buildRegisterCard(),
                  ),
                ),
                const SizedBox(height: 16),

                // Separador
                FadeSlideIn(
                  delay: const Duration(milliseconds: 200),
                  child: Row(
                    children: const [
                      Expanded(child: Divider(color: AppTheme.borderSubtle)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          'O',
                          style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSub,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                      Expanded(child: Divider(color: AppTheme.borderSubtle)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Conectar con Canvas
                FadeSlideIn(
                  delay: const Duration(milliseconds: 240),
                  child: BounceTap(
                    onTap: _handleCanvas,
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppTheme.canvasBrand.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: AppTheme.canvasBrand.withOpacity(0.25)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.school, size: 18, color: AppTheme.canvasBrand),
                          SizedBox(width: 8),
                          Text(
                            'Conectar con Canvas',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.canvasBrand,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Rol invitado
                FadeSlideIn(
                  delay: const Duration(milliseconds: 280),
                  child: Center(
                    child: TextButton(
                      onPressed: _isLoading
                          ? null
                          : () async {
                              setState(() => _isLoading = true);
                              await widget.appState.loginAsGuest();
                              if (mounted) {
                                setState(() => _isLoading = false);
                                _goToApp();
                              }
                            },
                      child: const Text(
                        'Explorar sin cuenta',
                        style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSub,
                            fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Tarjeta login ──────────────────────────────────────────────
  Widget _buildLoginCard() {
    return _card(
      key: const ValueKey('login'),
      child: Form(
        key: _signInKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Iniciar sesion',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textMain),
            ),
            const SizedBox(height: 14),

            // Usuario
            TextFormField(
              controller: _usernameSignInCtrl,
              decoration: const InputDecoration(
                labelText: 'Usuario',
                prefixIcon: Icon(Icons.person_outline, size: 20),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Ingresa tu usuario' : null,
            ),
            const SizedBox(height: 10),

            // Contrasena
            TextFormField(
              controller: _passwordSignInCtrl,
              obscureText: _obscureSignIn,
              decoration: InputDecoration(
                labelText: 'Contrasena',
                prefixIcon: const Icon(Icons.lock_outline, size: 20),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureSignIn
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                    color: AppTheme.textSub,
                  ),
                  onPressed: () =>
                      setState(() => _obscureSignIn = !_obscureSignIn),
                ),
              ),
              validator: (v) =>
                  v == null || v.length < 6 ? 'Minimo 6 caracteres' : null,
            ),
            const SizedBox(height: 18),

            AppButton(
              text: 'Entrar',
              isLoading: _isLoading,
              width: double.infinity,
              onTap: _handleLogin,
            ),
            const SizedBox(height: 10),

            // Olvidé contraseña + crear cuenta
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _isLoading ? null : _handleForgotPassword,
                  style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32)),
                  child: const Text(
                    'Olvide mi contrasena',
                    style: TextStyle(fontSize: 12, color: AppTheme.textSub),
                  ),
                ),
                TextButton(
                  onPressed: _isLoading
                      ? null
                      : () => setState(() => _mode = 'register'),
                  style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32)),
                  child: const Text(
                    'Crear cuenta',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Tarjeta registro ───────────────────────────────────────────
  Widget _buildRegisterCard() {
    return _card(
      key: const ValueKey('register'),
      child: Form(
        key: _signUpKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Crear cuenta',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textMain),
            ),
            const SizedBox(height: 14),

            // Usuario
            TextFormField(
              controller: _usernameSignUpCtrl,
              decoration: const InputDecoration(
                labelText: 'Usuario',
                prefixIcon: Icon(Icons.person_outline, size: 20),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Ingresa un usuario' : null,
            ),
            const SizedBox(height: 10),

            // Contrasena
            TextFormField(
              controller: _passwordSignUpCtrl,
              obscureText: _obscureSignUp,
              decoration: InputDecoration(
                labelText: 'Contrasena (min. 6 caracteres)',
                prefixIcon: const Icon(Icons.lock_outline, size: 20),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureSignUp
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                    color: AppTheme.textSub,
                  ),
                  onPressed: () =>
                      setState(() => _obscureSignUp = !_obscureSignUp),
                ),
              ),
              validator: (v) =>
                  v == null || v.length < 6 ? 'Minimo 6 caracteres' : null,
            ),
            const SizedBox(height: 6),

            // Nota seguridad
            Row(
              children: const [
                Icon(Icons.shield_outlined,
                    size: 11, color: AppTheme.healthWater),
                SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Contrasena guardada con hash + salt. Nunca en texto plano.',
                    style: TextStyle(fontSize: 10, color: AppTheme.textSub),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            AppButton(
              text: 'Registrarme',
              isLoading: _isLoading,
              width: double.infinity,
              onTap: _handleRegister,
            ),
            const SizedBox(height: 10),

            Center(
              child: TextButton(
                onPressed:
                    _isLoading ? null : () => setState(() => _mode = 'login'),
                style: TextButton.styleFrom(
                    padding: EdgeInsets.zero, minimumSize: const Size(0, 32)),
                child: const Text(
                  'Ya tengo cuenta',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child, Key? key}) {
    return Container(
      key: key,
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
      child: child,
    );
  }
}
