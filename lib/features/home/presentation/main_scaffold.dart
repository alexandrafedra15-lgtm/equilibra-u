import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/state/app_state.dart';
import 'home_screen.dart';
import '../../tasks/presentation/tasks_screen.dart';
import '../../schedule/presentation/schedule_screen.dart';
import '../../health/presentation/health_screen.dart';
import '../../gamification/presentation/profile_screen.dart';
import '../../onboarding/presentation/usage_tour_overlay.dart';

class MainScaffold extends StatefulWidget {
  final AppState appState;

  const MainScaffold({super.key, required this.appState});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> with WidgetsBindingObserver {
  int _currentIndex = 0;
  bool _tabVisible = true;
  bool _showUsageTour = false;
  late final List<Widget> _screens;

  static const List<Color> _moduleColors = [
    AppTheme.primary,    // Inicio
    AppTheme.primary,    // Tareas
    AppTheme.leaf,       // Horario
    AppTheme.water,      // Balance
    AppTheme.accentSand, // Perfil
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _screens = [
      HomeScreen(appState: widget.appState),
      TasksScreen(appState: widget.appState),
      ScheduleScreen(appState: widget.appState),
      HealthScreen(appState: widget.appState),
      ProfileScreen(appState: widget.appState),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowUsageTour());
  }

  Future<void> _maybeShowUsageTour() async {
    final user = widget.appState.currentUser;
    final hasLocalAccount = user != null && user.passwordHash.isNotEmpty;
    final hasCanvasAccount = widget.appState.canvasService.isConnected &&
        !widget.appState.canvasService.isDemoMode;
    if (!hasLocalAccount && !hasCanvasAccount) return;

    final isDone = await widget.appState.storage.isUsageTourDone();
    if (mounted && !isDone) setState(() => _showUsageTour = true);
  }

  Future<void> _finishUsageTour() async {
    await widget.appState.storage.setUsageTourDone(true);
    if (mounted) setState(() => _showUsageTour = false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final appState = widget.appState;
      if (appState.canvasService.isConnected && !appState.isSyncingCanvas) {
        final last = appState.lastCanvasSync;
        if (last == null || DateTime.now().difference(last).inMinutes >= 15) {
          appState.syncCanvasData(background: true);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = _moduleColors[_currentIndex];

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        return Stack(
          children: [
            Scaffold(
          backgroundColor: AppTheme.bgSand,
          body: AnimatedOpacity(
            opacity: _tabVisible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOutCubic,
            child: IndexedStack(
              index: _currentIndex,
              children: _screens,
            ),
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: AppTheme.bgSand,
              border: Border(top: BorderSide(color: AppTheme.borderSubtle, width: 1)),
            ),
            child: TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: activeColor.withOpacity(0.22)),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              builder: (context, indicatorColor, _) {
                return NavigationBarTheme(
                  data: NavigationBarThemeData(
                    indicatorColor: indicatorColor,
                    labelTextStyle: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return TextStyle(
                          fontFamily: AppTheme.fontSans,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          color: activeColor,
                        );
                      }
                      return const TextStyle(
                        fontFamily: AppTheme.fontSans,
                        fontWeight: FontWeight.w500,
                        fontSize: 11,
                        color: AppTheme.iconInactive,
                      );
                    }),
                  ),
                  child: NavigationBar(
                    backgroundColor: AppTheme.bgSand,
                    selectedIndex: _currentIndex,
                    onDestinationSelected: (index) {
                      setState(() {
                        _tabVisible = false;
                      });
                      Future.delayed(const Duration(milliseconds: 150), () {
                        if (mounted) {
                          setState(() {
                            _currentIndex = index;
                            _tabVisible = true;
                          });
                        }
                      });
                    },
                    indicatorColor: indicatorColor,
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.home_outlined, color: AppTheme.iconInactive),
                        selectedIcon: Icon(Icons.home_rounded, color: AppTheme.primary),
                        label: 'Inicio',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.check_circle_outline_rounded, color: AppTheme.iconInactive),
                        selectedIcon: Icon(Icons.check_circle_rounded, color: AppTheme.primary),
                        label: 'Tareas',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.calendar_today_outlined, color: AppTheme.iconInactive),
                        selectedIcon: Icon(Icons.calendar_today_rounded, color: AppTheme.leaf),
                        label: 'Horario',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.spa_outlined, color: AppTheme.iconInactive),
                        selectedIcon: Icon(Icons.spa_rounded, color: AppTheme.water),
                        label: 'Balance',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.person_outline_rounded, color: AppTheme.iconInactive),
                        selectedIcon: Icon(Icons.person_rounded, color: AppTheme.accentSand),
                        label: 'Perfil',
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
            ),
            if (_showUsageTour)
              Positioned.fill(
                child: UsageTourOverlay(onFinish: _finishUsageTour),
              ),
          ],
        );
      },
    );
  }
}
