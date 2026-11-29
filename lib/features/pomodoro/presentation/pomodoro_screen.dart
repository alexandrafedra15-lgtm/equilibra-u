import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/animated_widgets.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/app_sound.dart';

enum PomodoroMode { focus, shortBreak, longBreak }

class PomodoroScreen extends StatefulWidget {
  final AppState appState;
  final String? initialTask;

  const PomodoroScreen({super.key, required this.appState, this.initialTask});

  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen>
    with TickerProviderStateMixin {
  PomodoroMode _mode = PomodoroMode.focus;
  Timer? _timer;
  int _secondsLeft = 25 * 60;
  bool _isRunning = false;
  String _selectedCourse = 'General';

  late AnimationController _breatheCtrl;
  late Animation<double> _breatheAnim;

  final Map<PomodoroMode, int> _durations = {
    PomodoroMode.focus: 25 * 60,
    PomodoroMode.shortBreak: 5 * 60,
    PomodoroMode.longBreak: 15 * 60,
  };

  Color _getGradientStart(PomodoroMode mode) {
    switch (mode) {
      case PomodoroMode.focus:
        return AppTheme.tomato;
      case PomodoroMode.shortBreak:
        return AppTheme.leaf;
      case PomodoroMode.longBreak:
        return const Color(0xFF1E93A5);
    }
  }

  Color _getGradientEnd(PomodoroMode mode) {
    switch (mode) {
      case PomodoroMode.focus:
        return AppTheme.tomatoDark;
      case PomodoroMode.shortBreak:
        return AppTheme.primary;
      case PomodoroMode.longBreak:
        return const Color(0xFF167A8A);
    }
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

    _breatheCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _breatheAnim = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(parent: _breatheCtrl, curve: Curves.easeInOut),
    );
    if (widget.initialTask != null && widget.initialTask!.trim().isNotEmpty) {
      _selectedCourse = widget.initialTask!.trim();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _breatheCtrl.dispose();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    super.dispose();
  }

  void _switchMode(PomodoroMode mode) {
    _timer?.cancel();
    _breatheCtrl.stop();
    _breatheCtrl.value = 0.0;
    setState(() {
      _mode = mode;
      _secondsLeft = _durations[mode]!;
      _isRunning = false;
    });
  }

  void _toggleTimer() {
    AppSound().playTap();
    if (_isRunning) {
      _timer?.cancel();
      _breatheCtrl.stop();
      _breatheCtrl.value = 0.0;
      setState(() => _isRunning = false);
    } else {
      if (_mode == PomodoroMode.focus) {
        AppSound().playFocusStart();
      }
      final disableAnim = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (!disableAnim) {
        _breatheCtrl.repeat(reverse: true);
      }
      setState(() => _isRunning = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_secondsLeft > 0) {
          setState(() => _secondsLeft--);
        } else {
          _timer?.cancel();
          _breatheCtrl.stop();
          _breatheCtrl.value = 0.0;
          _isRunning = false;
          _handleSessionCompleted();
        }
      });
    }
  }

  void _handleSessionCompleted() {
    AppSound().playFocusEnd();
    if (_mode == PomodoroMode.focus) {
      widget.appState.awardXp(50, reason: 'Sesión Pomodoro: $_selectedCourse');
      NotificationService().showPomodoroCompleted(courseName: _selectedCourse);
      _showCompletionDialog(
        title: '¡Sesión de Estudio Completada!',
        message:
            '¡Excelente concentración! Ganaste +50 XP.\nTómate 5 minutos de pausa activa.',
        nextMode: PomodoroMode.shortBreak,
      );
    } else {
      _showCompletionDialog(
        title: '¡Descanso terminado!',
        message: 'Tu mente está recargada. Listo para otro bloque de estudio.',
        nextMode: PomodoroMode.focus,
      );
    }
  }

  void _showCompletionDialog({
    required String title,
    required String message,
    required PomodoroMode nextMode,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (nextMode == PomodoroMode.shortBreak) ...[
              const SizedBox(height: 16),
              AppButton(
                text: 'Tomar un vaso de agua (+15 XP)',
                height: 48,
                icon: const Icon(Icons.water_drop, size: 18, color: Colors.white),
                onTap: () {
                  widget.appState.addWaterGlass();
                  Navigator.of(context).pop();
                  _switchMode(nextMode);
                },
              ),
            ],
          ],
        ),
        actions: [
          AppButton.text(
            text: 'Continuar',
            height: 44,
            onTap: () {
              Navigator.of(context).pop();
              _switchMode(nextMode);
            },
          ),
        ],
      ),
    );
  }

  void _resetTimer() {
    _timer?.cancel();
    _breatheCtrl.stop();
    _breatheCtrl.value = 0.0;
    setState(() {
      _secondsLeft = _durations[_mode]!;
      _isRunning = false;
    });
  }

  String _formatTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final totalSeconds = _durations[_mode]!;
    final progress = (_secondsLeft / totalSeconds).clamp(0.0, 1.0);
    final disableAnim = MediaQuery.of(context).disableAnimations;
    final currentStart = _getGradientStart(_mode);
    final currentEnd = _getGradientEnd(_mode);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: currentStart),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        builder: (context, animStart, _) {
          return TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: currentEnd),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
            builder: (context, animEnd, _) {
              final gradStart = animStart ?? currentStart;
              final gradEnd = animEnd ?? currentEnd;

              return Scaffold(
                backgroundColor: gradStart,
                appBar: AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  iconTheme: const IconThemeData(color: Colors.white),
                  title: const Text(
                    'Estudio Focalizado',
                    style: TextStyle(
                      fontFamily: AppTheme.fontSans,
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                ),
                body: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [gradStart, gradEnd],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24.0,
                        vertical: 16.0,
                      ),
                      child: Column(
                        children: [
                          // Mode Selector Tabs
                          FadeSlideIn(
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  _buildModeTab('Enfoque (25m)', PomodoroMode.focus),
                                  _buildModeTab('Descanso (5m)', PomodoroMode.shortBreak),
                                  _buildModeTab('Pausa (15m)', PomodoroMode.longBreak),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Course Selector Tag
                          FadeSlideIn(
                            delay: const Duration(milliseconds: 80),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.book_outlined,
                                  size: 16,
                                  color: Colors.white70,
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'Estudiando:',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Theme(
                                  data: Theme.of(context).copyWith(
                                    canvasColor: gradEnd,
                                  ),
                                  child: DropdownButton<String>(
                                    value: _selectedCourse,
                                    underline: const SizedBox(),
                                    icon: const Icon(
                                      Icons.arrow_drop_down,
                                      color: Colors.white,
                                    ),
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontSans,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                    items: [
                                      if (_selectedCourse != 'General' &&
                                          _selectedCourse != 'CS-201' &&
                                          _selectedCourse != 'MAT-301' &&
                                          _selectedCourse != 'FIS-102')
                                        DropdownMenuItem(
                                          value: _selectedCourse,
                                          child: Text(_selectedCourse),
                                        ),
                                      const DropdownMenuItem(
                                        value: 'General',
                                        child: Text('General / Tareas'),
                                      ),
                                      const DropdownMenuItem(
                                        value: 'CS-201',
                                        child: Text('CS-201: Algoritmos'),
                                      ),
                                      const DropdownMenuItem(
                                        value: 'MAT-301',
                                        child: Text('MAT-301: Cálculo'),
                                      ),
                                      const DropdownMenuItem(
                                        value: 'FIS-102',
                                        child: Text('FIS-102: Física'),
                                      ),
                                    ],
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _selectedCourse = val);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const Spacer(),

                          // Circular Timer with Tomato in center
                          FadeSlideIn(
                            delay: const Duration(milliseconds: 160),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Background ring
                                SizedBox(
                                  width: 250,
                                  height: 250,
                                  child: CircularProgressIndicator(
                                    value: 1.0,
                                    strokeWidth: 8,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white.withOpacity(0.20),
                                    ),
                                  ),
                                ),
                                // Active progress ring
                                SizedBox(
                                  width: 250,
                                  height: 250,
                                  child: CircularProgressIndicator(
                                    value: progress,
                                    strokeWidth: 8,
                                    valueColor: const AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                    strokeCap: StrokeCap.round,
                                  ),
                                ),
                                // Tomato + Time in center
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Tomato with breathing animation
                                    AnimatedBuilder(
                                      animation: _breatheAnim,
                                      builder: (context, child) {
                                        final scale = (_isRunning && !disableAnim)
                                            ? _breatheAnim.value
                                            : 1.0;
                                        return Transform.scale(
                                          scale: scale,
                                          child: child,
                                        );
                                      },
                                      child: CustomPaint(
                                        size: const Size(54, 54),
                                        painter: TomatoPainter(
                                          isBreak: _mode != PomodoroMode.focus,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    // Time in Fraunces white tabularFigures
                                    AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 300),
                                      child: Text(
                                        _formatTime(_secondsLeft),
                                        key: ValueKey(_secondsLeft ~/ 60),
                                        style: const TextStyle(
                                          fontFamily: AppTheme.fontSerif,
                                          fontSize: 44,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 400),
                                      transitionBuilder: (child, anim) =>
                                          FadeTransition(
                                        opacity: anim,
                                        child: child,
                                      ),
                                      child: Text(
                                        _mode == PomodoroMode.focus
                                            ? 'TIEMPO DE FOCO'
                                            : 'PAUSA ACTIVA',
                                        key: ValueKey(_mode),
                                        style: TextStyle(
                                          fontFamily: AppTheme.fontSans,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white.withOpacity(0.85),
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                    ),
                                    if (_mode == PomodoroMode.focus) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        '+50 XP al completar',
                                        style: TextStyle(
                                          fontFamily: AppTheme.fontSans,
                                          fontSize: 11,
                                          color: Colors.white.withOpacity(0.90),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const Spacer(),

                          // Controls
                          FadeSlideIn(
                            delay: const Duration(milliseconds: 240),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Reset button (secondary, white 20% background)
                                BounceTap(
                                  onTap: _resetTimer,
                                  child: Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withOpacity(0.20),
                                    ),
                                    child: const Icon(
                                      Icons.refresh,
                                      size: 24,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 24),
                                // Main Play/Pause button (white, with text/icon of theme color)
                                BounceTap(
                                  onTap: _toggleTimer,
                                  child: Container(
                                    width: 72,
                                    height: 72,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.20),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      _isRunning
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      size: 40,
                                      color: _mode == PomodoroMode.focus
                                          ? AppTheme.tomato
                                          : gradStart,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 24),
                                // Skip button (secondary, white 20% background)
                                BounceTap(
                                  onTap: () {
                                    _timer?.cancel();
                                    _breatheCtrl.stop();
                                    _breatheCtrl.value = 0.0;
                                    setState(() {
                                      _isRunning = false;
                                    });
                                    _handleSessionCompleted();
                                  },
                                  child: Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withOpacity(0.20),
                                    ),
                                    child: const Icon(
                                      Icons.skip_next_rounded,
                                      size: 24,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildModeTab(String label, PomodoroMode mode) {
    final isSelected = _mode == mode;
    final currentStart = _getGradientStart(_mode);

    return Expanded(
      child: BounceTap(
        onTap: () => _switchMode(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 6,
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontSans,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              color: isSelected
                  ? (_mode == PomodoroMode.focus ? AppTheme.tomato : currentStart)
                  : Colors.white.withOpacity(0.85),
            ),
          ),
        ),
      ),
    );
  }
}

class TomatoPainter extends CustomPainter {
  final bool isBreak;

  const TomatoPainter({required this.isBreak});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.56);
    final radius = size.width * 0.38;

    // Tomato body (circle)
    final bodyPaint = Paint()
      ..color = isBreak ? const Color(0xFF6DBE8A) : const Color(0xFFE5484D)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bodyPaint);

    // Soft highlight (upper left)
    final highlightPaint = Paint()
      ..color = Colors.white.withOpacity(0.35)
      ..style = PaintingStyle.fill;
    final highlightCenter =
        Offset(center.dx - radius * 0.35, center.dy - radius * 0.35);
    canvas.drawOval(
      Rect.fromCenter(
        center: highlightCenter,
        width: radius * 0.55,
        height: radius * 0.35,
      ),
      highlightPaint,
    );

    // Leaves crown on top
    final leafPaint = Paint()
      ..color = isBreak ? const Color(0xFF1F6B4E) : const Color(0xFF48BB78)
      ..style = PaintingStyle.fill;

    // Stem
    final stemPaint = Paint()
      ..color = isBreak ? const Color(0xFF134230) : const Color(0xFF2F855A)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx + 2, center.dy - radius - 6),
      stemPaint,
    );

    // Crown leaves radiating from top
    final topPoint = Offset(center.dx, center.dy - radius + 2);
    final path = Path();
    // left leaf
    path.moveTo(topPoint.dx, topPoint.dy);
    path.quadraticBezierTo(
      topPoint.dx - 12,
      topPoint.dy - 6,
      topPoint.dx - 14,
      topPoint.dy + 3,
    );
    path.quadraticBezierTo(
      topPoint.dx - 6,
      topPoint.dy + 2,
      topPoint.dx,
      topPoint.dy,
    );
    // right leaf
    path.moveTo(topPoint.dx, topPoint.dy);
    path.quadraticBezierTo(
      topPoint.dx + 12,
      topPoint.dy - 6,
      topPoint.dx + 14,
      topPoint.dy + 3,
    );
    path.quadraticBezierTo(
      topPoint.dx + 6,
      topPoint.dy + 2,
      topPoint.dx,
      topPoint.dy,
    );
    // center-left leaf
    path.moveTo(topPoint.dx, topPoint.dy);
    path.quadraticBezierTo(
      topPoint.dx - 4,
      topPoint.dy - 8,
      topPoint.dx - 2,
      topPoint.dy - 9,
    );
    path.quadraticBezierTo(
      topPoint.dx + 2,
      topPoint.dy - 4,
      topPoint.dx,
      topPoint.dy,
    );
    // center-right leaf
    path.moveTo(topPoint.dx, topPoint.dy);
    path.quadraticBezierTo(
      topPoint.dx + 6,
      topPoint.dy - 8,
      topPoint.dx + 8,
      topPoint.dy - 3,
    );
    path.quadraticBezierTo(
      topPoint.dx + 3,
      topPoint.dy,
      topPoint.dx,
      topPoint.dy,
    );

    canvas.drawPath(path, leafPaint);
  }

  @override
  bool shouldRepaint(TomatoPainter oldDelegate) =>
      oldDelegate.isBreak != isBreak;
}
