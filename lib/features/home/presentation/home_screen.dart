import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/animated_widgets.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/shine.dart';
import '../../canvas/presentation/canvas_connect_dialog.dart';
import '../../tasks/models/task_model.dart';
import '../../pomodoro/presentation/pomodoro_screen.dart';
import '../../../core/copy/phrases.dart';
import '../../../core/widgets/plant_companion.dart';

PageRoute _smoothRoute(Widget page) => PageRouteBuilder(
      pageBuilder: (_, anim, __) => page,
      transitionsBuilder: (_, anim, __, child) => SlideTransition(
        position: Tween<Offset>(
                begin: const Offset(1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
      transitionDuration: const Duration(milliseconds: 300),
    );

class HomeScreen extends StatefulWidget {
  final AppState appState;

  const HomeScreen({super.key, required this.appState});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final List<_XpToastEntry> _xpToasts = [];
  int _prevXp = 0;
  int _prevLevel = 1;
  int _toastId = 0;
  bool _hasObservedInitialization = false;

  late AnimationController _logoCtrl;
  late Animation<double> _logoScale;

  @override
  void initState() {
    super.initState();
    _prevXp = widget.appState.userStats.currentXp;
    _prevLevel = widget.appState.userStats.currentLevel;
    _hasObservedInitialization = widget.appState.isInitialized;
    widget.appState.addListener(_onStateChanged);

    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _logoScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.12), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.12, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _logoCtrl.dispose();
    widget.appState.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    final newXp = widget.appState.userStats.currentXp;
    final newLevel = widget.appState.userStats.currentLevel;
    if (!_hasObservedInitialization) {
      if (widget.appState.isInitialized) {
        _hasObservedInitialization = true;
        _prevXp = newXp;
        _prevLevel = newLevel;
      }
      return;
    }
    if (newXp > _prevXp) {
      final gained = newXp - _prevXp;
      final id = _toastId++;
      setState(() {
        _xpToasts.add(_XpToastEntry(id: id, amount: gained));
      });
    }
    if (newLevel > _prevLevel && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tu planta creció'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    _prevXp = newXp;
    _prevLevel = newLevel;
  }

  void _removeToast(int id) {
    if (mounted) setState(() => _xpToasts.removeWhere((t) => t.id == id));
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buenos días';
    if (hour < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  @override
  Widget build(BuildContext context) {
    final appState = widget.appState;
    final urgentTasks = appState.tasks
        .where((t) => !t.isHidden && t.status != TaskStatus.completada)
        .take(3)
        .toList();

    return Scaffold(
      backgroundColor: AppTheme.bgSand,
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: () async {
              if (appState.canvasService.isConnected) {
                try {
                  await appState.syncCanvasData();
                } catch (e) {
                  if (context.mounted) {
                    final isAuth = e.toString().toLowerCase().contains('token') ||
                        e.toString().toLowerCase().contains('401') ||
                        e.toString().toLowerCase().contains('unauthorized');
                    final msg = isAuth
                        ? 'Token de Canvas expirado. Reconecta tu cuenta.'
                        : 'No se pudo sincronizar Canvas. Revisa tu conexión.';
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(msg),
                        duration: const Duration(seconds: 4),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                }
              }
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 140,
                backgroundColor: AppTheme.bgSand,
                elevation: 0,
                scrolledUnderElevation: 0,
                automaticallyImplyLeading: false,
                leading: GestureDetector(
                  onTap: () => _logoCtrl.forward(from: 0),
                  child: AnimatedBuilder(
                    animation: _logoScale,
                    builder: (_, child) => Transform.scale(
                      scale: _logoScale.value,
                      child: child,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: AppLogo(size: 36, showWordmark: false, showTagline: false),
                    ),
                  ),
                ),
                actions: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final actionsWidth =
                          math.min(constraints.maxWidth, 260.0).toDouble();
                      return SizedBox(
                        width: actionsWidth,
                        child: Row(
                          children: [
                          BounceTap(
                            onTap: () => Navigator.of(context).push(
                              _smoothRoute(PomodoroScreen(appState: appState)),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceCard,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppTheme.borderSubtle,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.timer_outlined,
                                    color: AppTheme.tomato,
                                    size: 15,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Foco',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: AppTheme.textPrimary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: AnimatedBuilder(
                                animation: appState,
                                builder: (_, __) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: AppTheme.cardDecoration,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      PlantCompanion(
                                        level: appState.userStats.currentLevel,
                                        size: 28,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        'Nivel ${appState.userStats.currentLevel}',
                                        style: const TextStyle(
                                          fontFamily: AppTheme.fontSans,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ],
                        ),
                      );
                    },
                  ),
                ],
                flexibleSpace: LayoutBuilder(
                  builder: (context, constraints) {
                    final maxHeight = 140.0;
                    final minHeight = kToolbarHeight + MediaQuery.of(context).padding.top;
                    final delta = maxHeight - minHeight;
                    final progress = ((constraints.maxHeight - minHeight) / (delta > 0 ? delta : 1.0)).clamp(0.0, 1.0);
                    final rawName = appState.userStats.studentName.trim();
                    final firstName = rawName.isNotEmpty ? rawName.split(RegExp(r'\s+')).first : 'Estudiante';

                    return FlexibleSpaceBar(
                      collapseMode: CollapseMode.parallax,
                      titlePadding: const EdgeInsets.only(
                        left: AppTheme.screenPaddingHorizontal,
                        bottom: 14,
                      ),
                      title: Opacity(
                        opacity: (1.0 - progress).clamp(0.0, 1.0),
                        child: Text(
                          '${_getGreeting()}, $firstName',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      background: Padding(
                        padding: EdgeInsets.only(
                          left: AppTheme.screenPaddingHorizontal,
                          top: MediaQuery.of(context).padding.top + 16,
                        ),
                        child: Opacity(
                          opacity: progress,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AppLogo(size: 36, showWordmark: false, showTagline: false),
                              const SizedBox(height: 4),
                              Text(
                                '${_getGreeting()}, $firstName',
                                style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 26),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.screenPaddingHorizontal,
                  vertical: 12.0,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // ── Conectar Canvas (solo si NO está conectado) ───────────
                    if (!appState.canvasService.isConnected) ...[
                      FadeSlideIn(
                        index: 1,
                        child: BounceTap(
                          scaleFactor: 0.98,
                          onTap: () => showDialog(
                            context: context,
                            builder: (_) => CanvasConnectDialog(appState: appState),
                          ),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: AppTheme.cardDecoration,
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: AppTheme.tint(AppTheme.canvasBrand),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.school_rounded,
                                    color: AppTheme.canvasBrand,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Conectar Canvas LMS',
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: AppTheme.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppTheme.iconInactive,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppTheme.sectionSpacing),
                    ],

                    // ── Sección Hoy (Tarjeta Hero) ───────────────────────────
                    FadeSlideIn(
                      index: 2,
                      child: Text(
                        'HOY',
                        style: AppTheme.sectionTitleStyle,
                      ),
                    ),
                    const SizedBox(height: 12),

                    FadeSlideIn(
                      index: 3,
                      child: _TodayHeroCard(appState: appState),
                    ),

                    const SizedBox(height: 14),

                    // ── Tarjeta de Foco hacia Pomodoro ──────────────────────
                    FadeSlideIn(
                      index: 4,
                      child: _FocusPomodoroCard(appState: appState),
                    ),

                    const SizedBox(height: AppTheme.sectionSpacing),

                    // ── Sección Lo que viene ─────────────────────────────────
                    FadeSlideIn(
                      index: 5,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'LO QUE VIENE',
                            style: AppTheme.sectionTitleStyle,
                          ),
                          Text(
                            urgentTasks.length == 1
                                ? '1 pendiente'
                                : '${urgentTasks.length} pendientes',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (urgentTasks.isEmpty)
                      FadeSlideIn(
                        index: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
                          width: double.infinity,
                          decoration: AppTheme.cardDecoration,
                          child: Center(
                            child: Text(
                              'Nada pendiente. Respira.',
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: AppTheme.textSecondary,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      ...urgentTasks.asMap().entries.map((e) => FadeSlideIn(
                            index: 6 + e.key,
                            child: _AnimatedTaskRow(
                              task: e.value,
                              onToggle: () => appState.toggleTaskStatus(e.value),
                            ),
                          )),

                    const SizedBox(height: 32),
                  ]),
                ),
              ),
            ],
          ),
        ),

          // ── XP Toasts flotantes ──────────────────────────────────────────
          if (_xpToasts.isNotEmpty)
            Positioned(
              bottom: 90,
              right: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: _xpToasts
                    .map((t) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: XpToast(
                            amount: t.amount,
                            onDone: () => _removeToast(t.id),
                          ),
                        ))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  PageRoute _smoothRoute(Widget page) => PageRouteBuilder(
        pageBuilder: (_, anim, __) => page,
        transitionsBuilder: (_, anim, __, child) => SlideTransition(
          position: Tween<Offset>(
                  begin: const Offset(1, 0), end: Offset.zero)
              .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 300),
      );
}

class _XpToastEntry {
  final int id;
  final int amount;
  _XpToastEntry({required this.id, required this.amount});
}

// ─── Tarjeta Hero de Hoy con Anillo de Progreso ──────────────────────────────
class _TodayHeroCard extends StatelessWidget {
  final AppState appState;

  const _TodayHeroCard({required this.appState});

  @override
  Widget build(BuildContext context) {
    final metrics = appState.healthMetrics;
    final waterRatio = metrics.waterGlassesTarget > 0
        ? (metrics.waterGlassesCurrent / metrics.waterGlassesTarget).clamp(0.0, 1.0)
        : 0.0;
    final sleepRatio = (metrics.sleepHoursLastNight / 8.0).clamp(0.0, 1.0);
    final exerciseRatio = metrics.exerciseMinutesTarget > 0
        ? (metrics.exerciseMinutesCurrent / metrics.exerciseMinutesTarget).clamp(0.0, 1.0)
        : 0.0;
    final overallProgress = ((waterRatio + sleepRatio + exerciseRatio) / 3.0).clamp(0.0, 1.0);

    return Shine(
      period: const Duration(seconds: 5),
      intensity: 0.20,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.primary, AppTheme.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryDark.withOpacity(0.20),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Balance del día',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${metrics.healthStreakDays} días en racha activa',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontSans,
                          fontSize: 13,
                          color: Color(0xCCFFFFFF),
                        ),
                      ),
                    ],
                  ),
                ),
                // Anillo de progreso del día
                SizedBox(
                  width: 68,
                  height: 68,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.0, end: overallProgress),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (context, animatedProgress, _) {
                      final animatedPercent = (animatedProgress * 100).round();
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(68, 68),
                            painter: _DayRingPainter(
                              progress: animatedProgress,
                              trackColor: Colors.white.withOpacity(0.18),
                              progressColor: AppTheme.leaf,
                            ),
                          ),
                          Text(
                            '$animatedPercent%',
                            style: const TextStyle(
                              fontFamily: AppTheme.fontSerif,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),
            Divider(color: Colors.white.withOpacity(0.12), height: 1),
            const SizedBox(height: 16),

            // 3 Métricas en fila sin cajas ni bordes
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMetricItem(
                  icon: Icons.water_drop_rounded,
                  iconColor: const Color(0xFF67D8E6),
                  value: '${metrics.waterGlassesCurrent}/${metrics.waterGlassesTarget}',
                  label: 'Agua',
                  onTap: () => appState.addWaterGlass(),
                ),
                _buildMetricItem(
                  icon: Icons.nights_stay_rounded,
                  iconColor: const Color(0xFFB4A8F8),
                  value: metrics.sleepHoursLastNight == 0
                      ? 'Sin registrar'
                      : '${metrics.sleepHoursLastNight}h',
                  label: 'Sueño',
                  onTap: null,
                ),
                _buildMetricItem(
                  icon: Icons.directions_run_rounded,
                  iconColor: const Color(0xFFFFA892),
                  value: '${metrics.exerciseMinutesCurrent}m',
                  label: 'Cuerpo',
                  onTap: () => appState.logExercise(15),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
    required VoidCallback? onTap,
  }) {
    final content = Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 16),
            const SizedBox(width: 4),
            Text(
              value,
              style: const TextStyle(
                fontFamily: AppTheme.fontSerif,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppTheme.fontSans,
            fontSize: 12,
            color: Color(0x99FFFFFF),
          ),
        ),
      ],
    );

    if (onTap == null) return content;

    return BounceTap(
      onTap: onTap,
      child: content,
    );
  }
}

// ─── Tarjeta de Foco hacia Pomodoro ─────────────────────────────────────────
class _FocusPomodoroCard extends StatelessWidget {
  final AppState appState;

  const _FocusPomodoroCard({required this.appState});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    TaskModel? targetTask;

    final pendingTasks = appState.tasks.where((t) {
      if (t.isHidden || t.status == TaskStatus.completada) return false;
      final diff = t.dueDate.difference(now);
      return !diff.isNegative && diff.inDays <= 7;
    }).toList();

    if (pendingTasks.isNotEmpty) {
      pendingTasks.sort((a, b) => a.dueDate.compareTo(b.dueDate));
      targetTask = pendingTasks.first;
    }

    final String phrase;
    if (targetTask != null) {
      final days = targetTask.dueDate.difference(now).inDays;
      final daysText = days == 0
          ? 'hoy'
          : (days == 1 ? 'en 1 día' : 'en $days días');
      phrase = '${targetTask.displayTitle} vence $daysText. ¿Hacemos 25 minutos?';
    } else {
      phrase = AppPhrases.focusSuggestion();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.tomato,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomPaint(
                size: const Size(32, 32),
                painter: const TomatoPainter(isBreak: false),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  phrase,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontSans,
                    fontSize: 14,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          BounceTap(
            onTap: () {
              Navigator.of(context).push(
                _smoothRoute(
                  PomodoroScreen(
                    appState: appState,
                    initialTask: targetTask?.displayTitle,
                  ),
                ),
              );
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: const Text(
                'Empezar 25 min',
                style: TextStyle(
                  fontFamily: AppTheme.fontSans,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppTheme.tomato,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  _DayRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 6.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    final sweepAngle = 2 * 3.141592653589793 * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -3.141592653589793 / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_DayRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// ─── Fila de tarea con animación de check ────────────────────────────────────
class _AnimatedTaskRow extends StatefulWidget {
  final TaskModel task;
  final VoidCallback onToggle;

  const _AnimatedTaskRow({required this.task, required this.onToggle});

  @override
  State<_AnimatedTaskRow> createState() => _AnimatedTaskRowState();
}

class _AnimatedTaskRowState extends State<_AnimatedTaskRow>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 200));
    _scale = Tween<double>(begin: 1.0, end: 1.3).chain(
      CurveTween(curve: Curves.elasticOut),
    ).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _handleToggle() {
    _ctrl.forward(from: 0).then((_) => _ctrl.reverse());
    widget.onToggle();
  }

  @override
  Widget build(BuildContext context) {
    final days = widget.task.daysRemaining;
    final isDone = widget.task.status == TaskStatus.completada;
    final Color chipBg;
    final Color chipFg;
    final String chipLabel;

    if (isDone) {
      chipBg = AppTheme.tint(AppTheme.primary);
      chipFg = AppTheme.primary;
      chipLabel = 'Listo';
    } else if (widget.task.isOverdue) {
      chipBg = AppTheme.tomato;
      chipFg = Colors.white;
      chipLabel = 'Vencida';
    } else if (days <= 0) {
      chipBg = AppTheme.tomato;
      chipFg = Colors.white;
      chipLabel = 'Hoy';
    } else if (days == 1) {
      chipBg = AppTheme.tint(AppTheme.tomato);
      chipFg = AppTheme.tomato;
      chipLabel = '1d';
    } else if (days <= 3) {
      chipBg = AppTheme.tint(AppTheme.accentSand);
      chipFg = AppTheme.accentSand;
      chipLabel = '${days}d';
    } else {
      chipBg = AppTheme.tint(AppTheme.leaf);
      chipFg = AppTheme.leaf;
      chipLabel = '${days}d';
    }

    return BounceTap(
      onTap: _handleToggle,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: AppTheme.cardDecoration,
        child: Row(
          children: [
            ScaleTransition(
              scale: _scale,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                switchInCurve: Curves.elasticOut,
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Icon(
                  widget.task.status == TaskStatus.completada
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  key: ValueKey(widget.task.status),
                  color: widget.task.status == TaskStatus.completada
                      ? AppTheme.primary
                      : AppTheme.iconInactive,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (widget.task.isFromCanvas) ...[
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.courseColor(widget.task.displayCourseName),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                      Expanded(
                        child: Text(
                          widget.task.displayCourseName,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: widget.task.isFromCanvas
                                ? AppTheme.courseColor(widget.task.displayCourseName)
                                : AppTheme.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 250),
                    style: TextStyle(
                      fontFamily: AppTheme.fontSans,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: widget.task.status == TaskStatus.completada
                          ? AppTheme.textSecondary
                          : AppTheme.textPrimary,
                      decoration:
                          widget.task.status == TaskStatus.completada
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                    ),
                    child: Text(
                      widget.task.displayTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: chipBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                chipLabel,
                style: TextStyle(
                  fontFamily: AppTheme.fontSans,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: chipFg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
