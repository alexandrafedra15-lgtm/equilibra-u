import 'dart:async';
import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'core/state/app_state.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/home/presentation/main_scaffold.dart';
import 'features/auth/presentation/login_screen.dart';

class UPadApp extends StatefulWidget {
  const UPadApp({super.key});

  @override
  State<UPadApp> createState() => _UPadAppState();
}

class _UPadAppState extends State<UPadApp> {
  final AppState _appState = AppState();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Equilibra-U',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      builder: (context, child) {
        return ScrollConfiguration(
          behavior: const ScrollBehavior().copyWith(
            physics: const BouncingScrollPhysics(),
          ),
          child: child ?? const SizedBox(),
        );
      },
      home: AnimatedSplashScreen(appState: _appState),
    );
  }
}

class AnimatedSplashScreen extends StatefulWidget {
  final AppState appState;

  const AnimatedSplashScreen({super.key, required this.appState});

  @override
  State<AnimatedSplashScreen> createState() => _AnimatedSplashScreenState();
}

class _AnimatedSplashScreenState extends State<AnimatedSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _symbolScale;
  late final Animation<double> _symbolFade;
  late final Animation<double> _wordmarkFade;
  late final Animation<double> _wordmarkSlide;
  late final Animation<double> _taglineFade;

  bool _initialized = false;
  bool _isOnboardingDone = false;
  bool _disableAnimations = false;
  Timer? _staticTimer;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    // Símbolo: escala 0.6 -> 1.0 (máx 1.0) y fade (0.00 - 0.45)
    _symbolScale = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.00, 0.45, curve: Curves.easeOutBack),
      ),
    );
    _symbolFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.00, 0.45, curve: Curves.easeIn),
      ),
    );

    // Wordmark: fade + leve subida (0.40 - 0.80)
    _wordmarkFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.40, 0.80, curve: Curves.easeOutCubic),
      ),
    );
    _wordmarkSlide = Tween<double>(begin: 12.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.40, 0.80, curve: Curves.easeOutCubic),
      ),
    );

    // Eslogan: fade (0.75 - 1.00)
    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.75, 1.00, curve: Curves.easeIn),
      ),
    );

    _loadState();
  }

  Future<void> _loadState() async {
    final done = await widget.appState.storage.isOnboardingDone();
    final user = await widget.appState.storage.loadAuthUser();
    if (user != null) {
      widget.appState.currentUser = user;
    }
    _isOnboardingDone = done;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _startSplashFlow();
    }
  }

  Future<void> _startSplashFlow() async {
    _disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (_disableAnimations) {
      _controller.value = 1.0;
      _staticTimer = Timer(const Duration(milliseconds: 600), _navigateToNextScreen);
    } else {
      await _controller.forward();
      _navigateToNextScreen();
    }
  }

  void _navigateToNextScreen() {
    if (!mounted) return;

    final Widget targetScreen = !_isOnboardingDone
        ? OnboardingScreen(appState: widget.appState)
        : (widget.appState.currentUser != null &&
                (!widget.appState.currentUser!.isGuest ||
                    widget.appState.currentUser!.passwordHash.isEmpty)
            ? MainScaffold(appState: widget.appState)
            : LoginScreen(appState: widget.appState));

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: _disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 400),
        pageBuilder: (context, animation, secondaryAnimation) => targetScreen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return _disableAnimations
              ? child
              : FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _staticTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final symbolSize = screenWidth * 0.45;

    return Scaffold(
      backgroundColor: AppTheme.bgSand,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Símbolo (~45% del ancho de pantalla, centrado, contain en SizedBox fijo)
                FadeTransition(
                  opacity: _symbolFade,
                  child: ScaleTransition(
                    scale: _symbolScale,
                    child: SizedBox(
                      width: symbolSize,
                      height: symbolSize,
                      child: Image.asset(
                        'assets/images/logo_symbol_colored.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Wordmark con "U" en accentRose (Intervalo 0.40 - 0.80)
                Transform.translate(
                  offset: Offset(0, _wordmarkSlide.value),
                  child: Opacity(
                    opacity: _wordmarkFade.value,
                    child: RichText(
                      textAlign: TextAlign.center,
                      text: const TextSpan(
                        style: TextStyle(
                          fontFamily: AppTheme.fontSerif,
                          fontSize: 32,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.5,
                        ),
                        children: [
                          TextSpan(
                            text: 'Equilibra-',
                            style: TextStyle(color: AppTheme.primary),
                          ),
                          TextSpan(
                            text: 'U',
                            style: TextStyle(color: AppTheme.accentRose),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Eslogan debajo del símbolo (Intervalo 0.75 - 1.00)
                Opacity(
                  opacity: _taglineFade.value,
                  child: const Text(
                    'Tu equilibrio, entre clase y clase.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.fontSans,
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
