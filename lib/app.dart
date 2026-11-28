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
  late final Animation<double> _equilibraFade;
  late final Animation<double> _equilibraSlide;
  late final Animation<double> _uFade;
  late final Animation<double> _uSlide;
  late final Animation<double> _taglineFade;

  bool _initialized = false;
  bool _isOnboardingDone = false;
  Timer? _staticTimer;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    // Símbolo: escala 0.6 -> 1.0 (Curves.easeOutBack) y fade (0.00 - 0.45)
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

    // Wordmark "Equilibra": fade + subida de 12 px (0.40 - 0.70)
    _equilibraFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.40, 0.70, curve: Curves.easeOut),
      ),
    );
    _equilibraSlide = Tween<double>(begin: 12.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.40, 0.70, curve: Curves.easeOut),
      ),
    );

    // "U": 150 ms después (0.475 - 0.80) con fade + subida de 12 px
    _uFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.475, 0.80, curve: Curves.easeOut),
      ),
    );
    _uSlide = Tween<double>(begin: 12.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.475, 0.80, curve: Curves.easeOut),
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
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (disableAnimations) {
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
        : (widget.appState.currentUser != null
            ? MainScaffold(appState: widget.appState)
            : LoginScreen(appState: widget.appState));

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (context, animation, secondaryAnimation) => targetScreen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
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
    return Scaffold(
      backgroundColor: const Color(0xFFFAF4E8),
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Símbolo
                FadeTransition(
                  opacity: _symbolFade,
                  child: ScaleTransition(
                    scale: _symbolScale,
                    child: Image.asset(
                      'assets/images/logo_symbol_colored.png',
                      width: 96,
                      height: 96,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Wordmark con staggered fade & slide
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Transform.translate(
                      offset: Offset(0, _equilibraSlide.value),
                      child: Opacity(
                        opacity: _equilibraFade.value,
                        child: const Text(
                          'Equilibra-',
                          style: TextStyle(
                            fontFamily: AppTheme.fontSerif,
                            fontSize: 30,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primary,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(0, _uSlide.value),
                      child: Opacity(
                        opacity: _uFade.value,
                        child: const Text(
                          'U',
                          style: TextStyle(
                            fontFamily: AppTheme.fontSerif,
                            fontSize: 30,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.accentRose,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Eslogan con fade final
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
