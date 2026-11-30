import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/state/app_state.dart';
import '../../../core/widgets/animated_widgets.dart';
import '../../../core/widgets/shine.dart';
import '../../../core/copy/phrases.dart';
import '../../../core/services/app_sound.dart';
import '../models/health_entry.dart';

class HealthScreen extends StatefulWidget {
  final AppState appState;

  const HealthScreen({super.key, required this.appState});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  String? _floatingWaterText;
  String? _floatingExerciseText;
  int _waterBadgeId = 0;
  int _exerciseBadgeId = 0;
  int? _pulsingWaterIndex;
  bool _showCelebration = false;
  bool _goalsInitialized = false;
  static final Set<String> _celebratedToday = {};
  double _lastSleepStep = 0.0;
  HealthEntry? _lastEntry;
  bool _showUndoBar = false;
  Timer? _undoTimer;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _pulseAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.3), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.3, end: 0.95), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.95, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _lastSleepStep = widget.appState.healthMetrics.sleepHoursLastNight;
    widget.appState.addListener(_onAppStateChanged);
    _markGoalsAlreadyMet();
  }

  void _onAppStateChanged() {
    _markGoalsAlreadyMet();
    if (mounted) setState(() {});
  }

  void _markGoalsAlreadyMet() {
    if (_goalsInitialized || !widget.appState.isInitialized) return;
    final metrics = widget.appState.healthMetrics;
    final today = DateTime.now();
    final dayKey = '${today.year}-${today.month}-${today.day}';
    if (metrics.waterGlassesTarget > 0 &&
        metrics.waterGlassesCurrent >= metrics.waterGlassesTarget) {
      _celebratedToday.add('${dayKey}_water');
    }
    if (metrics.sleepHoursTarget > 0 &&
        metrics.sleepHoursLastNight >= metrics.sleepHoursTarget) {
      _celebratedToday.add('${dayKey}_sleep');
    }
    if (metrics.exerciseMinutesTarget > 0 &&
        metrics.exerciseMinutesCurrent >= metrics.exerciseMinutesTarget) {
      _celebratedToday.add('${dayKey}_exercise');
    }
    _lastSleepStep = metrics.sleepHoursLastNight;
    _goalsInitialized = true;
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    widget.appState.removeListener(_onAppStateChanged);
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _onWaterTap() {
    AppHaptics.light();
    final entry = widget.appState.addWaterGlass();
    if (entry == null) return;
    _pulseCtrl.forward(from: 0);

    _showUndo(entry);

    setState(() {
      _pulsingWaterIndex = widget.appState.healthMetrics.waterGlassesCurrent - 1;
      _waterBadgeId++;
      _floatingWaterText = '+1';
    });

    _checkGoals();
  }

  void _onRemoveWaterTap() {
    if (widget.appState.healthMetrics.waterGlassesCurrent <= 0) return;
    AppHaptics.light();
    widget.appState.removeLastWaterGlass();
    _pulseCtrl.stop();
    _pulseCtrl.value = 0;
    _undoTimer?.cancel();
    setState(() {
      _pulsingWaterIndex = null;
      _waterBadgeId++;
      _showUndoBar = false;
      _lastEntry = null;
      _floatingWaterText = '-1';
    });
  }

  void _onExerciseTap(int minutes) {
    AppHaptics.light();
    final entry = widget.appState.logExercise(minutes);
    _showUndo(entry);

    setState(() {
      _exerciseBadgeId++;
      _floatingExerciseText = '+${minutes}m';
    });

    _checkGoals();
  }

  void _showUndo(HealthEntry entry) {
    _undoTimer?.cancel();
    setState(() {
      _lastEntry = entry;
      _showUndoBar = true;
    });
    _undoTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() {
          _showUndoBar = false;
          _lastEntry = null;
        });
      }
    });
  }

  void _onUndoTap() {
    final entry = _lastEntry;
    if (entry != null) {
      widget.appState.undoHealthEntry(entry);
      _undoTimer?.cancel();
      setState(() {
        _showUndoBar = false;
        _lastEntry = null;
      });
    }
  }

  void _onSleepChanged(double val) {
    final rounded = double.parse(val.toStringAsFixed(1));
    if ((rounded - _lastSleepStep).abs() >= 0.5) {
      AppHaptics.light();
      _lastSleepStep = rounded;
    }
    widget.appState.updateSleep(rounded);
    _checkGoals();
  }

  void _checkGoals() {
    if (!_goalsInitialized) return;
    final metrics = widget.appState.healthMetrics;
    final today = DateTime.now();
    final dayKey = '${today.year}-${today.month}-${today.day}';

    bool shouldCelebrate = false;
    if (metrics.waterGlassesTarget > 0 &&
        metrics.waterGlassesCurrent >= metrics.waterGlassesTarget &&
        !_celebratedToday.contains('${dayKey}_water')) {
      _celebratedToday.add('${dayKey}_water');
      shouldCelebrate = true;
    } else if (metrics.sleepHoursTarget > 0 &&
        metrics.sleepHoursLastNight >= metrics.sleepHoursTarget &&
        !_celebratedToday.contains('${dayKey}_sleep')) {
      _celebratedToday.add('${dayKey}_sleep');
      shouldCelebrate = true;
    } else if (metrics.exerciseMinutesTarget > 0 &&
        metrics.exerciseMinutesCurrent >= metrics.exerciseMinutesTarget &&
        !_celebratedToday.contains('${dayKey}_exercise')) {
      _celebratedToday.add('${dayKey}_exercise');
      shouldCelebrate = true;
    }

    if (shouldCelebrate && mounted) {
      AppSound().playSuccess();
      setState(() => _showCelebration = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final metrics = widget.appState.healthMetrics;

    return Scaffold(
      backgroundColor: AppTheme.bgSand,
      appBar: AppBar(
        backgroundColor: AppTheme.bgSand,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: null,
        toolbarHeight: 0,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.screenPaddingHorizontal,
              vertical: 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Encabezado simple con racha ─────────────────────────────
                FadeSlideIn(
                  index: 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('EQUILIBRIO', style: AppTheme.sectionTitleStyle),
                      const SizedBox(height: 4),
                      Text(
                        '${metrics.healthStreakDays} días en equilibrio',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppTheme.sectionSpacing),

                // ── AGUA ─────────────────────────────────────────────────────
                FadeSlideIn(
                  index: 1,
                  child: Text('AGUA', style: AppTheme.sectionTitleStyle),
                ),
                const SizedBox(height: 12),
                FadeSlideIn(
                  index: 1,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2FA8B8), Color(0xFF1E93A5)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2FA8B8).withOpacity(0.25),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${metrics.waterGlassesCurrent} / ${metrics.waterGlassesTarget} vasos',
                              style: AppTheme.metricNumberColored(Colors.white),
                            ),
                            const Icon(
                              Icons.water_drop_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppPhrases.waterProgress(
                            metrics.waterGlassesCurrent,
                            metrics.waterGlassesTarget,
                          ),
                          style: const TextStyle(
                            fontFamily: AppTheme.fontSans,
                            fontSize: 13,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Drops row (interactive with 350ms bottom-up fill animation)
                        AnimatedBuilder(
                          animation: _pulseAnim,
                          builder: (context, _) {
                            return Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: List.generate(metrics.waterGlassesTarget, (i) {
                                final filled = i < metrics.waterGlassesCurrent;
                                final isLastFilled = i == metrics.waterGlassesCurrent - 1;
                                final scale = (i == _pulsingWaterIndex && _pulseCtrl.isAnimating)
                                    ? _pulseAnim.value
                                    : 1.0;
                                return GestureDetector(
                                  onTap: isLastFilled
                                      ? _onRemoveWaterTap
                                      : (filled ? null : _onWaterTap),
                                  child: Transform.scale(
                                    scale: scale,
                                    child: TweenAnimationBuilder<double>(
                                      key: ValueKey('water-drop-$i'),
                                      tween: Tween<double>(
                                        begin: filled ? 1.0 : 0.0,
                                        end: filled ? 1.0 : 0.0,
                                      ),
                                      duration: const Duration(milliseconds: 350),
                                      curve: Curves.easeOutCubic,
                                      builder: (context, fillProgress, _) {
                                        return Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            Icon(
                                              Icons.water_drop_outlined,
                                              size: 28,
                                              color: Colors.white.withOpacity(0.40),
                                            ),
                                            if (fillProgress > 0)
                                              ClipRect(
                                                clipper: _WaterDropClipper(fillProgress),
                                                child: const Icon(
                                                  Icons.water_drop_rounded,
                                                  size: 28,
                                                  color: Colors.white,
                                                ),
                                              ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                );
                              }),
                            );
                          },
                        ),
                        const SizedBox(height: 20),
                        // Add water white button with floating +1
                        Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            BounceTap(
                              onTap: _onWaterTap,
                              child: Container(
                                width: double.infinity,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.08),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: const Text(
                                  '+ Vaso de agua',
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontSans,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E93A5),
                                  ),
                                ),
                              ),
                            ),
                            if (_floatingWaterText != null)
                              Positioned(
                                top: -20,
                                child: _FloatingBadge(
                                  key: ValueKey(_waterBadgeId),
                                  text: _floatingWaterText!,
                                  onEnd: () {
                                    if (mounted) setState(() => _floatingWaterText = null);
                                  },
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: AppTheme.sectionSpacing),

                // ── SUEÑO ─────────────────────────────────────────────────────
                FadeSlideIn(
                  index: 2,
                  child: Text('SUEÑO', style: AppTheme.sectionTitleStyle),
                ),
                const SizedBox(height: 12),
                FadeSlideIn(
                  index: 2,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF8573E0), Color(0xFF6F5BD0)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF8573E0).withOpacity(0.25),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Big value with vertical slide AnimatedSwitcher
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0.0, 0.4),
                                end: Offset.zero,
                              ).animate(CurvedAnimation(
                                parent: anim,
                                curve: Curves.easeOutCubic,
                              )),
                              child: child,
                            ),
                          ),
                          child: Text(
                            metrics.sleepHoursLastNight == 0
                                ? 'Sin registrar'
                                : '${metrics.sleepHoursLastNight} h',
                            key: ValueKey(metrics.sleepHoursLastNight),
                            style: AppTheme.metricNumberColored(Colors.white),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Meta: ${metrics.sleepHoursTarget} h',
                          style: const TextStyle(
                            fontFamily: AppTheme.fontSans,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppPhrases.sleepProgress(
                            metrics.sleepHoursLastNight,
                            metrics.sleepHoursTarget,
                          ),
                          style: const TextStyle(
                            fontFamily: AppTheme.fontSans,
                            fontSize: 13,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: Colors.white,
                            inactiveTrackColor: Colors.white.withOpacity(0.40),
                            thumbColor: Colors.white,
                            overlayColor: Colors.white.withOpacity(0.20),
                            valueIndicatorColor: Colors.white,
                            valueIndicatorTextStyle: const TextStyle(
                              fontFamily: AppTheme.fontSans,
                              color: Color(0xFF6F5BD0),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: Slider(
                            value: metrics.sleepHoursLastNight,
                            min: 0.0,
                            max: 12.0,
                            divisions: 24,
                            label: metrics.sleepHoursLastNight == 0
                                ? 'Sin registrar'
                                : '${metrics.sleepHoursLastNight}h',
                            onChanged: _onSleepChanged,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: AppTheme.sectionSpacing),

                // ── MOVIMIENTO ───────────────────────────────────────────────
                FadeSlideIn(
                  index: 3,
                  child: Text('MOVIMIENTO', style: AppTheme.sectionTitleStyle),
                ),
                const SizedBox(height: 12),
                FadeSlideIn(
                  index: 3,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF26B4E), Color(0xFFE5533A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFF26B4E).withOpacity(0.25),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Value display
                        Text(
                          '${metrics.exerciseMinutesCurrent} / ${metrics.exerciseMinutesTarget} min',
                          style: AppTheme.metricNumberColored(Colors.white),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppPhrases.movementProgress(
                            metrics.exerciseMinutesCurrent,
                            metrics.exerciseMinutesTarget,
                          ),
                          style: const TextStyle(
                            fontFamily: AppTheme.fontSans,
                            fontSize: 13,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Single progress bar with spring curve
                        AnimatedProgressBar(
                          value: metrics.exerciseProgress,
                          color: Colors.white,
                          backgroundColor: Colors.white.withOpacity(0.40),
                          height: 7,
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeOutBack,
                        ),
                        const SizedBox(height: 18),
                        // Activity chips with floating badge
                        Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _buildExerciseChip('15m Caminata', 15),
                                _buildExerciseChip('30m Ejercicio', 30),
                                _buildExerciseChip('20m Yoga', 20),
                              ],
                            ),
                            if (_floatingExerciseText != null)
                              Positioned(
                                top: -24,
                                child: _FloatingBadge(
                                  key: ValueKey(_exerciseBadgeId),
                                  text: _floatingExerciseText!,
                                  onEnd: () {
                                    if (mounted) setState(() => _floatingExerciseText = null);
                                  },
                                ),
                              ),
                          ],
                        ),
                        if (widget.appState.todayExerciseEntries.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Entradas de hoy',
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontSans,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                ...widget.appState.todayExerciseEntries.map((entry) => Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 3),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${entry.amount} min (+${entry.xpAwarded} XP)',
                                        style: const TextStyle(
                                          fontFamily: AppTheme.fontSans,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.white,
                                        ),
                                      ),
                                      BounceTap(
                                        onTap: () {
                                          widget.appState.removeExerciseEntry(entry);
                                          _undoTimer?.cancel();
                                          if (_lastEntry?.id == entry.id) {
                                            setState(() {
                                              _showUndoBar = false;
                                              _lastEntry = null;
                                            });
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.25),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),

          // Undo pill bar: "Registrado · Deshacer" por 5 s
          if (_showUndoBar && _lastEntry != null)
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  builder: (context, val, child) {
                    return Opacity(
                      opacity: val,
                      child: Transform.translate(
                        offset: Offset(0, 10 * (1 - val)),
                        child: child,
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Registrado',
                          style: TextStyle(
                            fontFamily: AppTheme.fontSans,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '·',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        BounceTap(
                          onTap: _onUndoTap,
                          child: const Text(
                            'Deshacer',
                            style: TextStyle(
                              fontFamily: AppTheme.fontSans,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFF2B33D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Particle celebration overlay
          if (_showCelebration)
            _CelebrationOverlay(
              onEnd: () {
                if (mounted) setState(() => _showCelebration = false);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildExerciseChip(String label, int minutes) {
    return BounceTap(
      onTap: () => _onExerciseTap(minutes),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: AppTheme.fontSans,
            color: Color(0xFFE5533A),
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}

class _WaterDropClipper extends CustomClipper<Rect> {
  final double progress;
  const _WaterDropClipper(this.progress);

  @override
  Rect getClip(Size size) {
    final top = size.height * (1.0 - progress.clamp(0.0, 1.0));
    return Rect.fromLTRB(0, top, size.width, size.height);
  }

  @override
  bool shouldReclip(_WaterDropClipper oldClipper) => oldClipper.progress != progress;
}

/// Floating badge (+1, +15m) that floats up and fades out
class _FloatingBadge extends StatefulWidget {
  final String text;
  final VoidCallback onEnd;

  const _FloatingBadge({super.key, required this.text, required this.onEnd});

  @override
  State<_FloatingBadge> createState() => _FloatingBadgeState();
}

class _FloatingBadgeState extends State<_FloatingBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _slide;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _slide = Tween<double>(begin: 0.0, end: -30.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic),
    );
    _opacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 70),
    ]).animate(_ctrl);

    _ctrl.forward().then((_) {
      if (mounted) widget.onEnd();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Transform.translate(
        offset: Offset(0, _slide.value),
        child: Opacity(
          opacity: _opacity.value,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              widget.text,
              style: const TextStyle(
                fontFamily: AppTheme.fontSans,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Brief celebration particles + flash
class _CelebrationOverlay extends StatefulWidget {
  final VoidCallback onEnd;

  const _CelebrationOverlay({required this.onEnd});

  @override
  State<_CelebrationOverlay> createState() => _CelebrationOverlayState();
}

class _CelebrationOverlayState extends State<_CelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  final List<_HealthParticle> _particles = [];

  @override
  void initState() {
    super.initState();
    final rng = math.Random();
    const colors = [
      Color(0xFF2FA8B8),
      Color(0xFF6DBE8A),
      Color(0xFFF2B33D),
      Color(0xFFF26B4E),
      Color(0xFF8573E0),
      Colors.white,
    ];
    for (int i = 0; i < 32; i++) {
      final angle = rng.nextDouble() * 2 * math.pi;
      final speed = 80.0 + rng.nextDouble() * 120.0;
      final color = colors[rng.nextInt(colors.length)];
      final size = 4.0 + rng.nextDouble() * 5.0;
      _particles.add(_HealthParticle(
        angle: angle,
        speed: speed,
        color: color,
        size: size,
      ));
    }

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _ctrl.forward().then((_) {
      if (mounted) widget.onEnd();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: Shine(
        period: const Duration(milliseconds: 1000),
        intensity: 0.40,
        once: true,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) => CustomPaint(
            size: MediaQuery.of(context).size,
            painter: _CelebrationPainter(
              particles: _particles,
              progress: _ctrl.value,
            ),
          ),
        ),
      ),
    );
  }
}

class _HealthParticle {
  final double angle;
  final double speed;
  final Color color;
  final double size;

  _HealthParticle({
    required this.angle,
    required this.speed,
    required this.color,
    required this.size,
  });
}

class _CelebrationPainter extends CustomPainter {
  final List<_HealthParticle> particles;
  final double progress;

  _CelebrationPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.4);
    final opacity = (1.0 - progress).clamp(0.0, 1.0);

    for (final p in particles) {
      final dist = p.speed * Curves.easeOutCubic.transform(progress);
      final pos = center +
          Offset(math.cos(p.angle) * dist, math.sin(p.angle) * dist);
      final paint = Paint()
        ..color = p.color.withOpacity(opacity)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pos, p.size * (1.0 - progress * 0.4), paint);
    }
  }

  @override
  bool shouldRepaint(_CelebrationPainter oldDelegate) => true;
}
